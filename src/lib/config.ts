/**
 * Public, build-time configuration. Reads PUBLIC_* env with safe fallbacks so
 * the app stays runnable in development even before secrets are wired up.
 */
import { env } from '$env/dynamic/public';

const num = (v: string | undefined, fallback: number) => {
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
};

export const config = {
  siteUrl: env.PUBLIC_SITE_URL || 'https://swipeandchill.veniplex.dev',
  initialResultLimit: num(env.PUBLIC_INITIAL_RESULT_LIMIT, 20),
  maxLocalPlayers: num(env.PUBLIC_MAX_LOCAL_PLAYERS, 6),
  maxRoomPlayers: num(env.PUBLIC_MAX_ROOM_PLAYERS, 6),
  maxMoodSelections: num(env.PUBLIC_MAX_MOOD_SELECTIONS, 3),
  maxGenreSelections: num(env.PUBLIC_MAX_GENRE_SELECTIONS, 3),
  ratingAverageThreshold: num(env.PUBLIC_RATING_AVERAGE_THRESHOLD, 6.0),
  ratingTopThreshold: num(env.PUBLIC_RATING_TOP_THRESHOLD, 7.5),
  defaultRegion: env.PUBLIC_TMDB_DEFAULT_REGION || 'DE',
  githubRepo: 'veniplex/swipeandchill'
} as const;

export const RELEASE_MIN_YEAR = 1895;
export const RELEASE_DEFAULT_START = 1990;
export const CURRENT_YEAR = new Date().getFullYear();
