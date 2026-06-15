import type {
  MediaChoice,
  RuntimeBucket,
  RatingChoice,
  NotabilityChoice,
  ContentLevel,
  WatchLanguage
} from './constants';

/** A single player's preference payload (spec §9). */
export interface Preferences {
  media: MediaChoice;
  moods: string[];
  genres: string[];
  runtime: RuntimeBucket;
  releaseFrom: number;
  releaseTo: number;
  contentLevel: ContentLevel;
  watchLanguage: WatchLanguage;
  notability: NotabilityChoice;
  rating: RatingChoice;
  dealbreakers: string[];
  chaos: boolean;
}

/** Host/session-level filters that apply to everyone. */
export interface SessionFilters {
  providers: number[];
  region: string;
}

/** Normalised result card used across swipe / result / share UI. */
export interface ResultCard {
  id: number;
  mediaType: 'movie' | 'tv';
  title: string;
  overview: string;
  posterUrl: string | null;
  backdropUrl: string | null;
  year: number | null;
  genres: string[];
  runtimeLabel: string | null;
  rating: number;
  matchScore: number;
  tmdbUrl: string;
}

export type Locale = 'de' | 'en';
