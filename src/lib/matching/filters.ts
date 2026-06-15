/**
 * Hard filters applied to candidate items (spec §10). Most filters are pushed
 * into the TMDB query; this module enforces the ones TMDB cannot express and
 * applies hidden/dealbreaker exclusions. Pure & testable.
 */
import { GENRES } from '$lib/constants';
import type { AggregatedPreferences } from './aggregate';

export interface HiddenSets {
  permanent: Set<string>; // `${mediaType}:${id}`
  temporary: Set<string>;
}

export const hiddenKey = (mediaType: 'movie' | 'tv', id: number) => `${mediaType}:${id}`;

export interface FilterableItem {
  id: number;
  mediaType: 'movie' | 'tv';
  genreIds: number[];
  year: number | null;
  runtime: number | null;
  voteAverage: number;
}

const genreId = (slug: string, m: 'movie' | 'tv') => {
  const g = GENRES.find((x) => x.id === slug);
  return g ? (m === 'movie' ? g.movieId : g.tvId) : -1;
};

export function passesHardFilters(
  item: FilterableItem,
  agg: AggregatedPreferences,
  hidden: HiddenSets
): boolean {
  // Hidden titles.
  const key = hiddenKey(item.mediaType, item.id);
  if (hidden.permanent.has(key) || hidden.temporary.has(key)) return false;

  // Dealbreakers (spec §20).
  const db = agg.dealbreakers;
  if (db.has('no_series') && item.mediaType === 'tv') return false;
  if (db.has('no_horror') && item.genreIds.includes(genreId('horror', item.mediaType))) return false;
  if (db.has('no_docs') && item.genreIds.includes(genreId('documentary', item.mediaType))) return false;
  if (db.has('no_long') && item.mediaType === 'movie' && (item.runtime ?? 0) > 150) return false;
  if (db.has('no_pre2000') && item.year != null && item.year < 2000) return false;

  // Release window (lower bound only as hard; upper handled in query + soft score).
  if (item.year != null && item.year < agg.releaseFrom) return false;

  return true;
}

/** Deduplicate by media+id, keeping the highest scored entry. */
export function dedupe<T extends { id: number; mediaType: 'movie' | 'tv'; matchScore: number }>(
  items: T[]
): T[] {
  const map = new Map<string, T>();
  for (const it of items) {
    const k = hiddenKey(it.mediaType, it.id);
    const existing = map.get(k);
    if (!existing || it.matchScore > existing.matchScore) map.set(k, it);
  }
  return [...map.values()];
}
