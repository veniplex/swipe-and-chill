/**
 * Central gameplay constants: genres, moods, runtime + rating thresholds.
 * Genre ids map to TMDB genre ids (movie + tv share most ids).
 */

export type MediaType = 'movie' | 'tv';

export interface GenreOption {
  id: string;
  /** TMDB genre id for movies */
  movieId: number;
  /** TMDB genre id for tv (may differ) */
  tvId: number;
  emoji: string;
  label: { de: string; en: string };
}

// TMDB movie genre ids / tv genre ids. Where tv lacks an equivalent we fall back
// to the closest tv genre (e.g. Action -> Action & Adventure 10759).
export const GENRES: GenreOption[] = [
  { id: 'action', movieId: 28, tvId: 10759, emoji: '💥', label: { de: 'Action', en: 'Action' } },
  { id: 'comedy', movieId: 35, tvId: 35, emoji: '😂', label: { de: 'Comedy', en: 'Comedy' } },
  { id: 'thriller', movieId: 53, tvId: 9648, emoji: '🔪', label: { de: 'Thriller', en: 'Thriller' } },
  { id: 'horror', movieId: 27, tvId: 9648, emoji: '👻', label: { de: 'Horror', en: 'Horror' } },
  { id: 'scifi', movieId: 878, tvId: 10765, emoji: '🚀', label: { de: 'Sci-Fi', en: 'Sci-Fi' } },
  { id: 'fantasy', movieId: 14, tvId: 10765, emoji: '🐉', label: { de: 'Fantasy', en: 'Fantasy' } },
  { id: 'drama', movieId: 18, tvId: 18, emoji: '🎭', label: { de: 'Drama', en: 'Drama' } },
  { id: 'romance', movieId: 10749, tvId: 18, emoji: '💕', label: { de: 'Romance', en: 'Romance' } },
  { id: 'animation', movieId: 16, tvId: 16, emoji: '🎨', label: { de: 'Animation', en: 'Animation' } },
  { id: 'crime', movieId: 80, tvId: 80, emoji: '🕵️', label: { de: 'Crime', en: 'Crime' } },
  { id: 'documentary', movieId: 99, tvId: 99, emoji: '📽️', label: { de: 'Doku', en: 'Documentary' } },
  { id: 'mystery', movieId: 9648, tvId: 9648, emoji: '🔍', label: { de: 'Mystery', en: 'Mystery' } },
  { id: 'adventure', movieId: 12, tvId: 10759, emoji: '🗺️', label: { de: 'Abenteuer', en: 'Adventure' } },
  { id: 'family', movieId: 10751, tvId: 10751, emoji: '👨‍👩‍👧', label: { de: 'Familie', en: 'Family' } }
];

export interface MoodOption {
  id: string;
  emoji: string;
  label: { de: string; en: string };
  /** Genre ids this mood softly favours, used by the scorer. */
  genres: string[];
  /** Soft popularity hint: 'high' mainstream, 'low' hidden gem, null neutral. */
  notability?: 'high' | 'low' | null;
}

export const MOODS: MoodOption[] = [
  { id: 'funny', emoji: '😄', label: { de: 'Lustig', en: 'Funny' }, genres: ['comedy'] },
  { id: 'thrilling', emoji: '😬', label: { de: 'Spannend', en: 'Thrilling' }, genres: ['thriller', 'mystery'] },
  { id: 'romantic', emoji: '🥰', label: { de: 'Romantisch', en: 'Romantic' }, genres: ['romance'] },
  { id: 'dark', emoji: '🌑', label: { de: 'Düster', en: 'Dark' }, genres: ['crime', 'thriller', 'horror'] },
  { id: 'cozy', emoji: '☕', label: { de: 'Cozy', en: 'Cozy' }, genres: ['family', 'comedy', 'romance'] },
  { id: 'action', emoji: '💥', label: { de: 'Actionreich', en: 'Action-packed' }, genres: ['action', 'adventure'] },
  { id: 'mindblowing', emoji: '🤯', label: { de: 'Mind-blowing', en: 'Mind-blowing' }, genres: ['scifi', 'mystery'] },
  { id: 'light', emoji: '🍿', label: { de: 'Leicht verdaulich', en: 'Easy watch' }, genres: ['comedy', 'family'] },
  { id: 'datenight', emoji: '🍷', label: { de: 'Date Night', en: 'Date Night' }, genres: ['romance', 'comedy'] },
  { id: 'weird', emoji: '🤪', label: { de: 'Weird', en: 'Weird' }, genres: ['scifi', 'fantasy'], notability: 'low' },
  { id: 'epic', emoji: '⚔️', label: { de: 'Epic', en: 'Epic' }, genres: ['adventure', 'fantasy', 'action'] },
  { id: 'brainoff', emoji: '🧠', label: { de: 'Brain Off', en: 'Brain Off' }, genres: ['action', 'comedy'] },
  { id: 'hiddengem', emoji: '💎', label: { de: 'Hidden Gem', en: 'Hidden Gem' }, genres: [], notability: 'low' }
];

export type RuntimeBucket = 'short' | 'normal' | 'epic' | 'any';

// Technical runtime limits (minutes). For TV these refer to episode runtime.
export const MOVIE_RUNTIME = {
  short: { lte: 90 },
  normal: { lte: 120 },
  epic: { gte: 121 }
};
export const TV_EPISODE_RUNTIME = {
  short: { lte: 30 },
  normal: { lte: 50 },
  epic: { gte: 51 }
};

export type RatingChoice = 'any' | 'average' | 'top';
export type NotabilityChoice = 'mainstream' | 'gem' | 'any';
export type ContentLevel = 'family' | 'normal' | 'adult' | 'any';
export type WatchLanguage = 'de' | 'en';
export type MediaChoice = 'movie' | 'tv' | 'any';

export const DEALBREAKERS = [
  { id: 'no_horror', label: { de: 'Kein Horror', en: 'No horror' } },
  { id: 'no_docs', label: { de: 'Keine Dokus', en: 'No documentaries' } },
  { id: 'no_long', label: { de: 'Keine langen Filme', en: 'No long movies' } },
  { id: 'no_series', label: { de: 'Keine Serien', en: 'No series' } },
  { id: 'no_subtitles', label: { de: 'Keine Untertitel', en: 'No subtitles' } },
  { id: 'no_pre2000', label: { de: 'Nichts vor 2000', en: 'Nothing before 2000' } }
] as const;

// Certification mapping per region (DE uses FSK). Used as a hard filter.
export const CERTIFICATIONS: Record<string, Record<Exclude<ContentLevel, 'any'>, string[]>> = {
  DE: {
    family: ['0', '6'],
    normal: ['0', '6', '12'],
    adult: ['16', '18']
  },
  US: {
    family: ['G', 'PG'],
    normal: ['G', 'PG', 'PG-13'],
    adult: ['R', 'NC-17']
  }
};
