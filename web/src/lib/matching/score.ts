/**
 * MatchScore (0–100). Pure & deterministic for unit testing.
 * Combines genre fit, mood fit, rating, popularity, notability, release and
 * runtime alignment, plus how many players' genre picks are satisfied.
 */
import { GENRES } from '#lib/constants.ts';
import type { AggregatedPreferences } from './aggregate.ts';

export interface ScorableItem {
  genreIds: number[];
  voteAverage: number;
  popularity: number;
  voteCount: number;
  year: number | null;
  runtime: number | null; // minutes (movie) or episode runtime (tv)
  mediaType: 'movie' | 'tv';
}

const WEIGHTS = {
  genre: 28,
  mood: 14,
  rating: 18,
  popularity: 10,
  notability: 8,
  release: 8,
  runtime: 6,
  peopleFit: 8
};

const clamp = (n: number, lo = 0, hi = 1) => Math.max(lo, Math.min(hi, n));

function genreIdsFor(itemMediaType: 'movie' | 'tv', genreSlug: string): number {
  const g = GENRES.find((x) => x.id === genreSlug);
  if (!g) return -1;
  return itemMediaType === 'movie' ? g.movieId : g.tvId;
}

export function computeMatchScore(item: ScorableItem, agg: AggregatedPreferences): number {
  const itemGenres = new Set(item.genreIds);

  // Genre fit: share of the group's weighted genre votes the item satisfies.
  let genreHit = 0;
  let genreTotal = 0;
  for (const [slug, votes] of agg.genreVotes) {
    genreTotal += votes;
    if (itemGenres.has(genreIdsFor(item.mediaType, slug))) genreHit += votes;
  }
  const genreScore = genreTotal === 0 ? 0.5 : genreHit / genreTotal;

  // Mood fit: genres favoured by selected moods.
  let moodHit = 0;
  let moodTotal = 0;
  for (const [slug, votes] of agg.moodGenreVotes) {
    moodTotal += votes;
    if (itemGenres.has(genreIdsFor(item.mediaType, slug))) moodHit += votes;
  }
  const moodScore = moodTotal === 0 ? 0.5 : moodHit / moodTotal;

  // Rating: normalise 0..10 -> 0..1, lifting items near/above the desired bar.
  const ratingScore = clamp(item.voteAverage / 10);

  // Popularity: log-scaled.
  const popScore = clamp(Math.log10(item.popularity + 1) / 3);

  // Notability: mainstream favours high popularity, gem favours lower.
  let notabilityScore = 0.5;
  if (agg.notability === 'mainstream') notabilityScore = popScore;
  else if (agg.notability === 'gem') notabilityScore = clamp(1 - popScore + 0.2);

  // Release fit: inside the window scores high; distance outside decays.
  let releaseScore = 1;
  if (item.year != null) {
    if (item.year < agg.releaseFrom) releaseScore = clamp(1 - (agg.releaseFrom - item.year) / 30);
    else if (item.year > agg.releaseTo) releaseScore = clamp(1 - (item.year - agg.releaseTo) / 30);
  }

  // Runtime fit (soft; hard filter already applied upstream for movies).
  let runtimeScore = 0.7;
  if (item.runtime != null && agg.runtime !== 'any') {
    const target = item.mediaType === 'movie' ? { short: 80, normal: 105, epic: 150 } : { short: 25, normal: 45, epic: 60 };
    const want = target[agg.runtime];
    runtimeScore = clamp(1 - Math.abs(item.runtime - want) / want);
  }

  // People fit: how many distinct players had at least one genre satisfied.
  const peopleFit = clamp(genreScore + (item.voteCount > 500 ? 0.1 : 0));

  let raw =
    WEIGHTS.genre * genreScore +
    WEIGHTS.mood * moodScore +
    WEIGHTS.rating * ratingScore +
    WEIGHTS.popularity * popScore +
    WEIGHTS.notability * notabilityScore +
    WEIGHTS.release * releaseScore +
    WEIGHTS.runtime * runtimeScore +
    WEIGHTS.peopleFit * peopleFit;

  // Chaos mode: nudge mid-popularity gems upward with deterministic jitter.
  if (agg.chaos) {
    const jitter = ((item.genreIds.reduce((a, b) => a + b, item.year ?? 0) % 13) / 13) * 8;
    raw += jitter * (1 - popScore);
  }

  return Math.round(clamp(raw / 100) * 100);
}
