/** Validation for JSON bodies. Error messages are stable codes, not UI text. */
import { error } from '@sveltejs/kit';
import { DEALBREAKERS, GENRES, MAX_GENRES, MAX_MOODS, MOODS, RELEASE_DEFAULT_START, RELEASE_MIN_YEAR, TIME_LIMITS, currentYear } from '#lib/constants.ts';
import type { Locale, Preferences, SessionFilters } from '#lib/types.ts';

type Json = Record<string, unknown>;

export async function readBody(request: Request): Promise<Json> {
  const body = await request.json().catch(() => null);
  if (!body || typeof body !== 'object' || Array.isArray(body)) error(400, 'invalid_body');
  return body as Json;
}

const isObject = (value: unknown): value is Json => typeof value === 'object' && value !== null;
const oneOf = <T extends string>(value: unknown, options: readonly T[], fallback: T): T =>
  options.includes(value as T) ? (value as T) : fallback;
const strings = (value: unknown): string[] =>
  Array.isArray(value) ? value.filter((v): v is string => typeof v === 'string') : [];
const known = (value: unknown, options: readonly { id: string }[], max: number) =>
  [...new Set(strings(value))].filter((id) => options.some((o) => o.id === id)).slice(0, max);
const year = (value: unknown, fallback: number) => {
  const n = Number(value);
  return Number.isInteger(n) ? Math.min(Math.max(n, RELEASE_MIN_YEAR), currentYear()) : fallback;
};

export const parseLocale = (value: unknown): Locale => (value === 'en' ? 'en' : 'de');

export function parsePreferences(value: unknown): Preferences {
  const p = isObject(value) ? value : {};
  const from = year(p.releaseFrom, RELEASE_DEFAULT_START);
  const to = year(p.releaseTo, currentYear());
  return {
    media: oneOf(p.media, ['movie', 'tv', 'any'], 'any'),
    moods: known(p.moods, MOODS, MAX_MOODS),
    genres: known(p.genres, GENRES, MAX_GENRES),
    runtime: oneOf(p.runtime, ['short', 'normal', 'epic', 'any'], 'any'),
    releaseFrom: Math.min(from, to),
    releaseTo: Math.max(from, to),
    contentLevel: oneOf(p.contentLevel, ['family', 'normal', 'adult', 'any'], 'any'),
    watchLanguage: parseLocale(p.watchLanguage),
    notability: oneOf(p.notability, ['mainstream', 'gem', 'any'], 'any'),
    rating: oneOf(p.rating, ['any', 'average', 'top'], 'any'),
    dealbreakers: known(p.dealbreakers, DEALBREAKERS, DEALBREAKERS.length),
    chaos: p.chaos === true
  };
}

export function parseFilters(value: unknown, defaultRegion: string): SessionFilters {
  const f = isObject(value) ? value : {};
  const providers = Array.isArray(f.providers) ? f.providers.filter((id) => Number.isInteger(id)).slice(0, 40) : [];
  const region = typeof f.region === 'string' && /^[A-Z]{2}$/.test(f.region) ? f.region : defaultRegion;
  const timeLimit = TIME_LIMITS.find((minutes) => minutes === f.timeLimit) ?? null;
  return { providers: providers as number[], region, timeLimit };
}

/** Title keys such as "movie:123". */
export const parseTitleKeys = (value: unknown) =>
  strings(value)
    .filter((key) => /^(movie|tv):\d+$/.test(key))
    .slice(0, 5000);
