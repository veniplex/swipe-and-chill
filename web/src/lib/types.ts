/** Shapes shared by the web app and, as JSON, by the iOS app. */

export type Locale = 'de' | 'en';
export type MediaType = 'movie' | 'tv';
export type MediaChoice = MediaType | 'any';
export type RuntimeBucket = 'short' | 'normal' | 'epic' | 'any';
export type RatingChoice = 'any' | 'average' | 'top';
export type NotabilityChoice = 'mainstream' | 'gem' | 'any';
export type ContentLevel = 'family' | 'normal' | 'adult' | 'any';

/** What one player is in the mood for. */
export interface Preferences {
  media: MediaChoice;
  moods: string[];
  genres: string[];
  runtime: RuntimeBucket;
  releaseFrom: number;
  releaseTo: number;
  contentLevel: ContentLevel;
  watchLanguage: Locale;
  notability: NotabilityChoice;
  rating: RatingChoice;
  dealbreakers: string[];
  chaos: boolean;
}

/** Filters that apply to the whole round. */
export interface SessionFilters {
  providers: number[];
  region: string;
  /** Minutes until the most liked title wins, in rooms only. */
  timeLimit?: number | null;
}

export interface TitleRef {
  id: number;
  mediaType: MediaType;
}

export interface ResultCard extends TitleRef {
  title: string;
  overview: string;
  posterUrl: string | null;
  backdropUrl: string | null;
  year: number | null;
  genres: string[];
  rating: number;
  matchScore: number;
  tmdbUrl: string;
}

export interface StreamingProvider {
  id: number;
  name: string;
  logo: string | null;
}

export interface TitleDetail extends TitleRef {
  title: string;
  overview: string;
  posterUrl: string | null;
  backdropUrl: string | null;
  year: number | null;
  rating: number;
  runtime: number | null;
  genres: string[];
  providers: StreamingProvider[];
  /** Page listing where to stream the title in this region. */
  watchUrl: string | null;
  trailerUrl: string | null;
  tmdbUrl: string;
  tagline: string | null;
  voteCount: number;
  /** Age rating in this region, such as "FSK 12". */
  certification: string | null;
  /** Series only. */
  seasons: number | null;
  /** Directors of a movie, creators of a series. */
  makers: string[];
  cast: { id: number; name: string; role: string; photo: string | null }[];
  /** Only if it differs from the title. */
  originalTitle: string | null;
  countries: string[];
  /** Such as "2024-03-14". */
  releasedOn: string | null;
  similar: (TitleRef & { title: string; posterUrl: string | null })[];
}

export type MatchKind = 'final' | 'close';
/** `like` = watch it, `skip` = not tonight, `seen` = already seen. */
export type Decision = 'like' | 'skip' | 'seen';

export type RoomPhase = 'lobby' | 'preferences' | 'swiping' | 'finished';

export interface RoomPlayer {
  id: string;
  name: string;
  isHost: boolean;
  isOnline: boolean;
  isMe: boolean;
  /** Has submitted preferences for this round. */
  isReady: boolean;
  /** Number of cards swiped this round. */
  swiped: number;
}

export interface RoomOutcome {
  /** `empty`: nothing on TMDB fits everyone's wishes. */
  kind: MatchKind | 'empty';
  items: ResultCard[];
  /** The time ran out, so the most liked title won. */
  timeUp?: boolean;
}

/** Everything a client needs to draw a room. Computed on the server. */
export interface RoomState {
  code: string;
  phase: RoomPhase;
  roundId: string | null;
  filters: SessionFilters;
  players: RoomPlayer[];
  cards: ResultCard[];
  /** Keys ("movie:123") of the cards this player has already swiped. */
  swiped: string[];
  outcome: RoomOutcome | null;
  /** When the time is up, in milliseconds. */
  endsAt: number | null;
}

export const titleKey = (title: TitleRef) => `${title.mediaType}:${title.id}`;
