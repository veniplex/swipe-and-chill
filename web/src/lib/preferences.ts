import { RELEASE_DEFAULT_START, currentYear } from './constants.ts';
import type { Locale, Preferences } from './types.ts';

export const defaultPreferences = (locale: Locale): Preferences => ({
  media: 'any',
  moods: [],
  genres: [],
  runtime: 'any',
  releaseFrom: RELEASE_DEFAULT_START,
  releaseTo: currentYear(),
  contentLevel: 'any',
  watchLanguage: locale,
  notability: 'any',
  rating: 'any',
  dealbreakers: [],
  chaos: false
});

/** Adds or removes an id, ignoring additions beyond `max`. */
export function toggle(list: string[], id: string, max = Infinity): string[] {
  if (list.includes(id)) return list.filter((x) => x !== id);
  return list.length < max ? [...list, id] : list;
}
