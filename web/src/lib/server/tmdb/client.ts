/** TMDB client. Server-only: `$app/env/private` cannot reach the browser. */
import { TMDB_API_BASE, TMDB_API_KEY, TMDB_READ_ACCESS_TOKEN } from '$app/env/private';
import type { Locale, MediaType } from '#lib/types.ts';
import type { TmdbDetail, TmdbList, TmdbProvider } from './types.ts';

const IMG = 'https://image.tmdb.org/t/p';

export const imageUrl = (path: string | null | undefined, size: 'w92' | 'w185' | 'w342' | 'w500' | 'w780' | 'w1280') =>
  path ? `${IMG}/${size}${path}` : null;

export const languageTag = (locale: Locale) => (locale === 'en' ? 'en-US' : 'de-DE');

const usesStub = new URL(TMDB_API_BASE).origin !== 'https://api.themoviedb.org';
export const hasTmdb = () => Boolean(TMDB_READ_ACCESS_TOKEN || TMDB_API_KEY || usesStub);

type Params = Record<string, string | number | undefined>;

async function tmdb<T>(path: string, params: Params): Promise<T> {
  const url = new URL(TMDB_API_BASE + path);
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== '') url.searchParams.set(key, String(value));
  }
  const headers: Record<string, string> = { accept: 'application/json' };
  if (TMDB_READ_ACCESS_TOKEN) headers.authorization = `Bearer ${TMDB_READ_ACCESS_TOKEN}`;
  else if (TMDB_API_KEY) url.searchParams.set('api_key', TMDB_API_KEY);

  const res = await fetch(url, { headers, signal: AbortSignal.timeout(8000) });
  if (!res.ok) throw new Error(`TMDB ${res.status} for ${path}`);
  return res.json() as Promise<T>;
}

export interface DiscoverParams {
  mediaType: MediaType;
  language: string;
  region: string;
  page: number;
  genres?: string;
  withoutGenres?: string;
  releaseFrom: number;
  releaseTo: number;
  runtimeGte?: number;
  runtimeLte?: number;
  ratingGte?: number;
  providers?: string;
  certification?: { gte?: string; lte?: string };
  sortBy: 'popularity.desc' | 'vote_average.desc';
  voteCountGte: number;
}

export function discover(p: DiscoverParams) {
  const movie = p.mediaType === 'movie';
  const date = movie ? 'primary_release_date' : 'first_air_date';
  return tmdb<TmdbList>(`/discover/${p.mediaType}`, {
    language: p.language,
    region: p.region,
    watch_region: p.region,
    page: p.page,
    include_adult: 'false',
    with_genres: p.genres,
    without_genres: p.withoutGenres,
    [`${date}.gte`]: `${p.releaseFrom}-01-01`,
    [`${date}.lte`]: `${p.releaseTo}-12-31`,
    'with_runtime.gte': movie ? p.runtimeGte : undefined,
    'with_runtime.lte': movie ? p.runtimeLte : undefined,
    'vote_average.gte': p.ratingGte,
    'vote_count.gte': p.voteCountGte,
    with_watch_providers: p.providers,
    certification_country: movie && p.certification ? p.region : undefined,
    'certification.gte': movie ? p.certification?.gte : undefined,
    'certification.lte': movie ? p.certification?.lte : undefined,
    sort_by: p.sortBy
  });
}

export const getDetail = (mediaType: MediaType, id: number, language: string) =>
  tmdb<TmdbDetail>(`/${mediaType}/${id}`, {
    language,
    append_to_response: `watch/providers,videos,credits,recommendations,${mediaType === 'movie' ? 'release_dates' : 'content_ratings'}`,
    include_video_language: `${language.slice(0, 2)},en`
  });

export const getProviders = (region: string, language: string) =>
  tmdb<{ results: TmdbProvider[] }>('/watch/providers/movie', { watch_region: region, language });

export const getTrending = (language: string, page: number) =>
  tmdb<TmdbList>('/trending/all/week', { language, page });
