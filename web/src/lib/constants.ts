/**
 * Genres, moods and limits. The iOS app mirrors these ids in
 * ios/SwipeAndChill/Models/Catalog.swift.
 */
import type { ContentLevel } from './types.ts';

type Label = { de: string; en: string };

export interface GenreOption {
  id: string;
  /** TMDB genre id for movies. */
  movieId: number;
  /** TMDB genre id for TV; the closest one where TV has no equivalent. */
  tvId: number;
  label: Label;
}

export const GENRES: GenreOption[] = [
  { id: 'action', movieId: 28, tvId: 10759, label: { de: 'Action', en: 'Action' } },
  { id: 'comedy', movieId: 35, tvId: 35, label: { de: 'Komödie', en: 'Comedy' } },
  { id: 'thriller', movieId: 53, tvId: 9648, label: { de: 'Thriller', en: 'Thriller' } },
  { id: 'horror', movieId: 27, tvId: 9648, label: { de: 'Horror', en: 'Horror' } },
  { id: 'scifi', movieId: 878, tvId: 10765, label: { de: 'Sci-Fi', en: 'Sci-Fi' } },
  { id: 'fantasy', movieId: 14, tvId: 10765, label: { de: 'Fantasy', en: 'Fantasy' } },
  { id: 'drama', movieId: 18, tvId: 18, label: { de: 'Drama', en: 'Drama' } },
  { id: 'romance', movieId: 10749, tvId: 18, label: { de: 'Romantik', en: 'Romance' } },
  { id: 'animation', movieId: 16, tvId: 16, label: { de: 'Animation', en: 'Animation' } },
  { id: 'crime', movieId: 80, tvId: 80, label: { de: 'Krimi', en: 'Crime' } },
  { id: 'documentary', movieId: 99, tvId: 99, label: { de: 'Doku', en: 'Documentary' } },
  { id: 'mystery', movieId: 9648, tvId: 9648, label: { de: 'Mystery', en: 'Mystery' } },
  { id: 'adventure', movieId: 12, tvId: 10759, label: { de: 'Abenteuer', en: 'Adventure' } },
  { id: 'family', movieId: 10751, tvId: 10751, label: { de: 'Familie', en: 'Family' } }
];

export interface MoodOption {
  id: string;
  label: Label;
  /** Genre ids this mood softly favours. */
  genres: string[];
}

export const MOODS: MoodOption[] = [
  { id: 'funny', label: { de: 'Lustig', en: 'Funny' }, genres: ['comedy'] },
  { id: 'thrilling', label: { de: 'Spannend', en: 'Thrilling' }, genres: ['thriller', 'mystery'] },
  { id: 'romantic', label: { de: 'Romantisch', en: 'Romantic' }, genres: ['romance'] },
  { id: 'dark', label: { de: 'Düster', en: 'Dark' }, genres: ['crime', 'thriller', 'horror'] },
  { id: 'cozy', label: { de: 'Gemütlich', en: 'Cozy' }, genres: ['family', 'comedy', 'romance'] },
  { id: 'action', label: { de: 'Actionreich', en: 'Action-packed' }, genres: ['action', 'adventure'] },
  { id: 'mindblowing', label: { de: 'Mind-blowing', en: 'Mind-blowing' }, genres: ['scifi', 'mystery'] },
  { id: 'light', label: { de: 'Leichte Kost', en: 'Easy watch' }, genres: ['comedy', 'family'] },
  { id: 'datenight', label: { de: 'Date Night', en: 'Date night' }, genres: ['romance', 'comedy'] },
  { id: 'weird', label: { de: 'Schräg', en: 'Weird' }, genres: ['scifi', 'fantasy'] },
  { id: 'epic', label: { de: 'Episch', en: 'Epic' }, genres: ['adventure', 'fantasy', 'action'] },
  { id: 'brainoff', label: { de: 'Kopf aus', en: 'Brain off' }, genres: ['action', 'comedy'] }
];

export const DEALBREAKERS = [
  { id: 'no_horror', label: { de: 'Kein Horror', en: 'No horror' } },
  { id: 'no_docs', label: { de: 'Keine Dokus', en: 'No documentaries' } },
  { id: 'no_long', label: { de: 'Nichts über 2½ Stunden', en: 'Nothing over 2½ hours' } },
  { id: 'no_pre2000', label: { de: 'Nichts vor 2000', en: 'Nothing before 2000' } }
] as const;

/** Movie runtime limits in minutes. */
export const MOVIE_RUNTIME = {
  short: { lte: 90 },
  normal: { gte: 80, lte: 120 },
  epic: { gte: 121 },
  any: {}
} as const satisfies Record<string, { gte?: number; lte?: number }>;

export const LONG_MOVIE_MINUTES = 150;

/** Age-rating window per region (DE uses FSK). */
export const CERTIFICATIONS: Record<string, Record<Exclude<ContentLevel, 'any'>, { gte?: string; lte?: string }>> = {
  DE: { family: { lte: '6' }, normal: { lte: '12' }, adult: { gte: '16' } },
  US: { family: { lte: 'PG' }, normal: { lte: 'PG-13' }, adult: { gte: 'R' } }
};

export const MAX_PLAYERS = 6;
export const MAX_MOODS = 3;
export const MAX_GENRES = 3;
/** Titles dealt at once. More follow until there is a match. */
export const DECK_SIZE = 20;
/** Deal more once somebody has fewer cards than this left. */
export const REFILL_BELOW = 5;
/** Every swipe reads and writes the whole room, so its deck cannot grow forever. */
export const MAX_ROOM_CARDS = 200;
/** Minutes a host can limit a round to. */
export const TIME_LIMITS = [3, 5, 10];
export const RATING_THRESHOLD = { any: undefined, average: 6, top: 7.5 } as const;

export const RELEASE_MIN_YEAR = 1920;
export const RELEASE_DEFAULT_START = 1990;
export const currentYear = () => new Date().getFullYear();

export const CODE_LENGTH = 6;
export const GITHUB_REPO = 'veniplex/swipeandchill';
