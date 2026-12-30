/** Typed access to this app's own API. Failures carry a stable code. */
import { dictionaries, type TranslationKey } from '#lib/i18n/dictionaries.ts';
import type { Decision, Locale, Preferences, ResultCard, RoomState, SessionFilters, StreamingProvider, TitleDetail, TitleRef } from '#lib/types.ts';

export class ApiError extends Error {
  readonly status: number;
  constructor(status: number, code: string) {
    super(code);
    this.status = status;
  }
}

/** Translation key for any thrown value. */
export function errorKey(cause: unknown): TranslationKey {
  if (!(cause instanceof ApiError)) return 'error.network';
  const key = `error.${cause.message}`;
  return key in dictionaries.de ? (key as TranslationKey) : 'error.generic';
}

async function call<T>(path: string, init?: RequestInit): Promise<T> {
  const res = await fetch(`/api/${path}`, init);
  const body = await res.json().catch(() => null);
  if (!res.ok) throw new ApiError(res.status, body?.message ?? 'generic');
  return body as T;
}

const post = <T>(path: string, body: unknown) =>
  call<T>(path, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });

const details = new Map<string, Promise<TitleDetail>>();

export const api = {
  deck: (preferences: Preferences[], filters: SessionFilters, hidden: string[], locale: Locale) =>
    post<{ results: ResultCard[] }>('match/results', { preferences, filters, hidden, locale }).then((r) => r.results),

  /** Cached, so prefetching the next cards makes their sheet open instantly. */
  detail(title: TitleRef, locale: Locale) {
    const query = `tmdb/detail?type=${title.mediaType}&id=${title.id}&lang=${locale}`;
    let request = details.get(query);
    if (!request) {
      request = call<TitleDetail>(query);
      details.set(query, request);
      request.catch(() => details.delete(query));
    }
    return request;
  },

  providers: (locale: Locale) =>
    call<{ providers: StreamingProvider[] }>(`tmdb/providers?lang=${locale}`).then((r) => r.providers),
  posters: (locale: Locale) => call<{ posters: string[] }>(`tmdb/trending?lang=${locale}`).then((r) => r.posters),

  deleteAccount: (idToken: string) =>
    call('account', { method: 'DELETE', headers: { authorization: `Bearer ${idToken}` } }),

  room: {
    create: (token: string, name: string) => post<RoomState>('room/create', { token, name }),
    join: (code: string, token: string, name: string) => post<RoomState>('room/join', { code, token, name }),
    state: (code: string, token: string, locale: Locale) => post<RoomState>('room/state', { code, token, locale }),
    start: (code: string, token: string, filters: SessionFilters, locale: Locale) =>
      post<RoomState>('room/start', { code, token, filters, locale }),
    preferences: (code: string, token: string, preferences: Preferences, hidden: string[], locale: Locale) =>
      post<RoomState>('room/preferences', { code, token, preferences, hidden, locale }),
    swipe: (code: string, token: string, title: TitleRef, decision: Decision | null, locale: Locale) =>
      post<RoomState>('room/swipe', { code, token, id: title.id, mediaType: title.mediaType, decision, locale }),
    /** Survives closing the tab. */
    leave: (code: string, token: string) =>
      navigator.sendBeacon('/api/room/leave', new Blob([JSON.stringify({ code, token })], { type: 'application/json' }))
  }
};
