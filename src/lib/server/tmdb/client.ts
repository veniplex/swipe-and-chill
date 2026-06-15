/**
 * Server-only TMDB client. Uses the v4 read-access token (bearer) when present,
 * otherwise falls back to the v3 api_key query param. NEVER import in client code.
 */
import { env } from '$env/dynamic/private';
import type {
  TmdbDiscoverResponse,
  TmdbDetail,
  TmdbProvidersResponse,
  TmdbDiscoverItem
} from './types';

const BASE = 'https://api.themoviedb.org/3';
export const IMG = 'https://image.tmdb.org/t/p';

export function hasTmdbCredentials() {
  return Boolean(env.TMDB_READ_ACCESS_TOKEN || env.TMDB_API_KEY);
}

async function tmdb<T>(path: string, params: Record<string, string | number | undefined> = {}): Promise<T> {
  const url = new URL(BASE + path);
  for (const [k, v] of Object.entries(params)) {
    if (v !== undefined && v !== '') url.searchParams.set(k, String(v));
  }

  const headers: Record<string, string> = { accept: 'application/json' };
  if (env.TMDB_READ_ACCESS_TOKEN) {
    headers.authorization = `Bearer ${env.TMDB_READ_ACCESS_TOKEN}`;
  } else if (env.TMDB_API_KEY) {
    url.searchParams.set('api_key', env.TMDB_API_KEY);
  } else {
    throw new Error('TMDB credentials missing');
  }

  const res = await fetch(url, { headers });
  if (!res.ok) {
    throw new Error(`TMDB ${res.status} for ${path}`);
  }
  return res.json() as Promise<T>;
}

export interface DiscoverParams {
  mediaType: 'movie' | 'tv';
  language: string; // e.g. de-DE
  region: string; // e.g. DE
  page?: number;
  withGenres?: string;
  releaseFrom?: number;
  releaseTo?: number;
  runtimeLte?: number;
  runtimeGte?: number;
  voteAverageGte?: number;
  withWatchProviders?: string; // pipe-separated provider ids
  watchRegion?: string;
  certificationCountry?: string;
  certificationLte?: string;
  sortBy?: string;
  voteCountGte?: number;
}

export function discover(p: DiscoverParams) {
  const dateGteKey = p.mediaType === 'movie' ? 'primary_release_date.gte' : 'first_air_date.gte';
  const dateLteKey = p.mediaType === 'movie' ? 'primary_release_date.lte' : 'first_air_date.lte';
  const runtimeLteKey = p.mediaType === 'movie' ? 'with_runtime.lte' : undefined;
  const runtimeGteKey = p.mediaType === 'movie' ? 'with_runtime.gte' : undefined;

  return tmdb<TmdbDiscoverResponse>(`/discover/${p.mediaType}`, {
    language: p.language,
    region: p.region,
    watch_region: p.watchRegion ?? p.region,
    page: p.page ?? 1,
    include_adult: 'false',
    with_genres: p.withGenres,
    [dateGteKey]: p.releaseFrom ? `${p.releaseFrom}-01-01` : undefined,
    [dateLteKey]: p.releaseTo ? `${p.releaseTo}-12-31` : undefined,
    ...(runtimeLteKey && p.runtimeLte ? { [runtimeLteKey]: p.runtimeLte } : {}),
    ...(runtimeGteKey && p.runtimeGte ? { [runtimeGteKey]: p.runtimeGte } : {}),
    'vote_average.gte': p.voteAverageGte,
    'vote_count.gte': p.voteCountGte ?? 50,
    with_watch_providers: p.withWatchProviders,
    certification_country: p.certificationCountry,
    'certification.lte': p.certificationLte,
    sort_by: p.sortBy ?? 'popularity.desc'
  });
}

export function getDetail(mediaType: 'movie' | 'tv', id: number, language: string) {
  return tmdb<TmdbDetail>(`/${mediaType}/${id}`, { language });
}

/** Full detail plus this region's flatrate watch providers in one request. */
export function getDetailWithProviders(mediaType: 'movie' | 'tv', id: number, language: string) {
  return tmdb<TmdbDetail & { 'watch/providers'?: { results: Record<string, { flatrate?: { provider_id: number; provider_name: string; logo_path: string | null }[] }> } }>(
    `/${mediaType}/${id}`,
    { language, append_to_response: 'watch/providers' }
  );
}

export function getProviders(mediaType: 'movie' | 'tv', region: string, language: string) {
  return tmdb<TmdbProvidersResponse>(`/watch/providers/${mediaType}`, {
    watch_region: region,
    language
  });
}

export function getTrending(language: string, page = 1) {
  return tmdb<TmdbDiscoverResponse>('/trending/all/week', { language, page });
}

export type { TmdbDiscoverItem };
