/**
 * Merge N players' preferences into a single query intent + soft-preference
 * weights. Pure and deterministic so it can be unit-tested.
 */
import type { Preferences } from '$lib/types';
import { GENRES, MOODS, type MediaChoice, type RuntimeBucket } from '$lib/constants';

export interface AggregatedPreferences {
  /** Resolved media type for querying. 'any' picks movie unless everyone wants tv. */
  media: MediaChoice;
  /** Genre id -> number of players who picked it (popularity within the group). */
  genreVotes: Map<string, number>;
  /** Genre ids favoured by selected moods, weighted. */
  moodGenreVotes: Map<string, number>;
  runtime: RuntimeBucket;
  releaseFrom: number;
  releaseTo: number;
  rating: Preferences['rating'];
  contentLevel: Preferences['contentLevel'];
  watchLanguage: Preferences['watchLanguage'];
  notability: Preferences['notability'];
  chaos: boolean;
  dealbreakers: Set<string>;
  playerCount: number;
}

function countVotes(prefs: Preferences[], pick: (p: Preferences) => string[]): Map<string, number> {
  const m = new Map<string, number>();
  for (const p of prefs) {
    for (const id of pick(p)) m.set(id, (m.get(id) ?? 0) + 1);
  }
  return m;
}

/** Pick the modal value, falling back to `fallback` on ties/empties. */
function majority<T extends string>(values: T[], fallback: T): T {
  const counts = new Map<T, number>();
  for (const v of values) counts.set(v, (counts.get(v) ?? 0) + 1);
  let best = fallback;
  let bestN = -1;
  for (const [v, n] of counts) {
    if (n > bestN) {
      best = v;
      bestN = n;
    }
  }
  return best;
}

export function aggregate(prefs: Preferences[]): AggregatedPreferences {
  const playerCount = prefs.length;

  // Media: if anyone insists on a specific type and nobody wants the opposite, honour it.
  const mediaVotes = prefs.map((p) => p.media);
  const wantsMovie = mediaVotes.includes('movie');
  const wantsTv = mediaVotes.includes('tv');
  let media: MediaChoice = 'any';
  if (wantsMovie && !wantsTv) media = 'movie';
  else if (wantsTv && !wantsMovie) media = 'tv';

  const moodGenreVotes = new Map<string, number>();
  for (const p of prefs) {
    for (const moodId of p.moods) {
      const mood = MOODS.find((m) => m.id === moodId);
      if (!mood) continue;
      for (const g of mood.genres) moodGenreVotes.set(g, (moodGenreVotes.get(g) ?? 0) + 1);
    }
  }

  return {
    media,
    genreVotes: countVotes(prefs, (p) => p.genres),
    moodGenreVotes,
    runtime: majority(prefs.map((p) => p.runtime), 'any'),
    releaseFrom: Math.min(...prefs.map((p) => p.releaseFrom)),
    releaseTo: Math.max(...prefs.map((p) => p.releaseTo)),
    rating: majority(prefs.map((p) => p.rating), 'any'),
    // strictest content level wins (family < normal < adult, 'any' is most permissive)
    contentLevel: pickStrictestContent(prefs),
    watchLanguage: majority(prefs.map((p) => p.watchLanguage), 'de'),
    notability: majority(prefs.map((p) => p.notability), 'any'),
    chaos: prefs.some((p) => p.chaos),
    dealbreakers: new Set(prefs.flatMap((p) => p.dealbreakers)),
    playerCount
  };
}

function pickStrictestContent(prefs: Preferences[]): Preferences['contentLevel'] {
  const order: Preferences['contentLevel'][] = ['family', 'normal', 'adult', 'any'];
  let strictest: Preferences['contentLevel'] = 'any';
  let idx = order.length;
  for (const p of prefs) {
    const i = order.indexOf(p.contentLevel);
    if (i < idx) {
      idx = i;
      strictest = p.contentLevel;
    }
  }
  return strictest;
}

/** Resolve the set of TMDB genre ids to query with, given aggregated votes. */
export function resolveGenreIds(agg: AggregatedPreferences, mediaType: 'movie' | 'tv'): string {
  const combined = new Map<string, number>();
  for (const [g, n] of agg.genreVotes) combined.set(g, (combined.get(g) ?? 0) + n * 2);
  for (const [g, n] of agg.moodGenreVotes) combined.set(g, (combined.get(g) ?? 0) + n);

  const top = [...combined.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 3)
    .map(([id]) => GENRES.find((g) => g.id === id))
    .filter((g): g is NonNullable<typeof g> => Boolean(g))
    .map((g) => (mediaType === 'movie' ? g.movieId : g.tvId));

  return [...new Set(top)].join('|');
}
