import { describe, it, expect } from 'vitest';
import { aggregate, resolveGenreIds } from './aggregate';
import { computeMatchScore, type ScorableItem } from './score';
import { passesHardFilters, hiddenKey, type FilterableItem, type HiddenSets } from './filters';
import type { Preferences } from '$lib/types';

const base: Preferences = {
  media: 'movie',
  moods: [],
  genres: [],
  runtime: 'any',
  releaseFrom: 1990,
  releaseTo: 2026,
  contentLevel: 'any',
  watchLanguage: 'de',
  notability: 'any',
  rating: 'any',
  dealbreakers: [],
  chaos: false
};

const pref = (over: Partial<Preferences> = {}): Preferences => ({ ...base, ...over });

describe('aggregate', () => {
  it('resolves shared media type, falls back to any on conflict', () => {
    expect(aggregate([pref({ media: 'movie' }), pref({ media: 'movie' })]).media).toBe('movie');
    expect(aggregate([pref({ media: 'movie' }), pref({ media: 'tv' })]).media).toBe('any');
  });

  it('widens the release window to cover everyone', () => {
    const a = aggregate([pref({ releaseFrom: 2000, releaseTo: 2010 }), pref({ releaseFrom: 1995, releaseTo: 2020 })]);
    expect(a.releaseFrom).toBe(1995);
    expect(a.releaseTo).toBe(2020);
  });

  it('picks the strictest content level', () => {
    expect(aggregate([pref({ contentLevel: 'family' }), pref({ contentLevel: 'adult' })]).contentLevel).toBe('family');
  });

  it('counts genre votes and resolves top tmdb ids', () => {
    const a = aggregate([pref({ genres: ['action', 'comedy'] }), pref({ genres: ['action'] })]);
    expect(a.genreVotes.get('action')).toBe(2);
    expect(resolveGenreIds(a, 'movie')).toContain('28'); // action movie id
  });
});

describe('computeMatchScore', () => {
  const agg = aggregate([pref({ genres: ['action'], moods: ['action'] })]);
  const item = (over: Partial<ScorableItem> = {}): ScorableItem => ({
    genreIds: [28],
    voteAverage: 7.5,
    popularity: 100,
    voteCount: 1000,
    year: 2015,
    runtime: 110,
    mediaType: 'movie',
    ...over
  });

  it('returns a value within 0..100', () => {
    const s = computeMatchScore(item(), agg);
    expect(s).toBeGreaterThanOrEqual(0);
    expect(s).toBeLessThanOrEqual(100);
  });

  it('scores a genre match higher than a mismatch', () => {
    const hit = computeMatchScore(item({ genreIds: [28] }), agg);
    const miss = computeMatchScore(item({ genreIds: [99] }), agg);
    expect(hit).toBeGreaterThan(miss);
  });

  it('rewards higher rated titles', () => {
    const good = computeMatchScore(item({ voteAverage: 8.5 }), agg);
    const bad = computeMatchScore(item({ voteAverage: 4 }), agg);
    expect(good).toBeGreaterThan(bad);
  });
});

describe('passesHardFilters', () => {
  const agg = aggregate([pref({ releaseFrom: 2000, dealbreakers: ['no_horror', 'no_series'] })]);
  const hidden: HiddenSets = { permanent: new Set(), temporary: new Set() };
  const fitem = (over: Partial<FilterableItem> = {}): FilterableItem => ({
    id: 1,
    mediaType: 'movie',
    genreIds: [28],
    year: 2015,
    runtime: 110,
    voteAverage: 7,
    ...over
  });

  it('excludes hidden titles', () => {
    const h: HiddenSets = { permanent: new Set([hiddenKey('movie', 1)]), temporary: new Set() };
    expect(passesHardFilters(fitem(), agg, h)).toBe(false);
  });

  it('honours dealbreakers', () => {
    expect(passesHardFilters(fitem({ genreIds: [27] }), agg, hidden)).toBe(false); // horror
    expect(passesHardFilters(fitem({ mediaType: 'tv' }), agg, hidden)).toBe(false); // series
  });

  it('excludes titles before the release window', () => {
    expect(passesHardFilters(fitem({ year: 1990 }), agg, hidden)).toBe(false);
    expect(passesHardFilters(fitem({ year: 2010 }), agg, hidden)).toBe(true);
  });
});
