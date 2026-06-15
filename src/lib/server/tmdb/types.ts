/** Minimal, typed subset of TMDB responses we actually consume. */

export interface TmdbDiscoverItem {
  id: number;
  title?: string; // movie
  name?: string; // tv
  original_title?: string;
  original_name?: string;
  overview: string;
  poster_path: string | null;
  backdrop_path: string | null;
  genre_ids: number[];
  vote_average: number;
  vote_count: number;
  popularity: number;
  release_date?: string; // movie
  first_air_date?: string; // tv
  original_language: string;
  adult?: boolean;
}

export interface TmdbDiscoverResponse {
  page: number;
  total_pages: number;
  total_results: number;
  results: TmdbDiscoverItem[];
}

export interface TmdbDetail extends TmdbDiscoverItem {
  runtime?: number; // movie, minutes
  episode_run_time?: number[]; // tv
  genres?: { id: number; name: string }[];
}

export interface TmdbProvider {
  provider_id: number;
  provider_name: string;
  logo_path: string | null;
  display_priority: number;
}

export interface TmdbProvidersResponse {
  results: TmdbProvider[];
}
