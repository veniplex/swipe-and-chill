/** The subset of TMDB responses this app reads. */

export interface TmdbTitle {
  id: number;
  title?: string; // movie
  name?: string; // tv
  overview: string;
  poster_path: string | null;
  backdrop_path: string | null;
  genre_ids: number[];
  vote_average: number;
  vote_count: number;
  popularity: number;
  release_date?: string; // movie
  first_air_date?: string; // tv
}

export interface TmdbList {
  page: number;
  total_pages: number;
  results: TmdbTitle[];
}

export interface TmdbProvider {
  provider_id: number;
  provider_name: string;
  logo_path: string | null;
  display_priority: number;
}

export interface TmdbVideo {
  site: string;
  type: string;
  key: string;
  official: boolean;
  iso_639_1: string;
}

export interface TmdbDetail extends TmdbTitle {
  runtime?: number; // movie, minutes
  episode_run_time?: number[]; // tv
  genres?: { id: number; name: string }[];
  tagline?: string;
  original_title?: string; // movie
  original_name?: string; // tv
  origin_country?: string[];
  number_of_seasons?: number; // tv
  created_by?: { name: string }[]; // tv
  credits?: {
    cast: { id: number; name: string; character: string; profile_path: string | null }[];
    crew: { name: string; job: string }[];
  };
  release_dates?: { results: { iso_3166_1: string; release_dates: { certification: string }[] }[] }; // movie
  content_ratings?: { results: { iso_3166_1: string; rating: string }[] }; // tv
  recommendations?: { results: TmdbTitle[] };
  videos?: { results: TmdbVideo[] };
  'watch/providers'?: { results: Record<string, { link?: string; flatrate?: TmdbProvider[] }> };
}
