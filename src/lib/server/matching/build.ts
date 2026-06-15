/**
 * Orchestrates a game's result set: aggregate prefs -> query TMDB -> hard filter
 * -> score -> sort -> limit. Server-only (imports the TMDB client).
 */
import type { Preferences, SessionFilters, ResultCard } from '$lib/types';
import {
  GENRES,
  MOVIE_RUNTIME,
  CERTIFICATIONS,
  type ContentLevel
} from '$lib/constants';
import { config } from '$lib/config';
import { aggregate, resolveGenreIds, type AggregatedPreferences } from '$lib/matching/aggregate';
import { computeMatchScore } from '$lib/matching/score';
import { passesHardFilters, dedupe, type HiddenSets } from '$lib/matching/filters';
import { discover, IMG, type TmdbDiscoverItem } from '$lib/server/tmdb/client';

const langTag = (l: 'de' | 'en') => (l === 'de' ? 'de-DE' : 'en-US');

function ratingThreshold(rating: AggregatedPreferences['rating']): number | undefined {
  if (rating === 'average') return config.ratingAverageThreshold;
  if (rating === 'top') return config.ratingTopThreshold;
  return undefined;
}

function genreSlugsFromIds(ids: number[], mediaType: 'movie' | 'tv'): string[] {
  return ids
    .map((id) => GENRES.find((g) => (mediaType === 'movie' ? g.movieId : g.tvId) === id))
    .filter((g): g is NonNullable<typeof g> => Boolean(g))
    .map((g) => g.id);
}

function yearOf(item: TmdbDiscoverItem): number | null {
  const d = item.release_date || item.first_air_date;
  if (!d) return null;
  const y = Number(d.slice(0, 4));
  return Number.isFinite(y) ? y : null;
}

function toResultCard(
  item: TmdbDiscoverItem,
  mediaType: 'movie' | 'tv',
  locale: 'de' | 'en',
  matchScore: number
): ResultCard {
  const genres = genreSlugsFromIds(item.genre_ids, mediaType)
    .map((slug) => GENRES.find((g) => g.id === slug)?.label[locale])
    .filter((x): x is string => Boolean(x))
    .slice(0, 3);

  return {
    id: item.id,
    mediaType,
    title: item.title || item.name || '—',
    overview: item.overview,
    posterUrl: item.poster_path ? `${IMG}/w500${item.poster_path}` : null,
    backdropUrl: item.backdrop_path ? `${IMG}/w780${item.backdrop_path}` : null,
    year: yearOf(item),
    genres,
    runtimeLabel: null,
    rating: Math.round(item.vote_average * 10) / 10,
    matchScore,
    tmdbUrl: `https://www.themoviedb.org/${mediaType}/${item.id}`
  };
}

export interface BuildOptions {
  preferences: Preferences[];
  filters: SessionFilters;
  hidden: HiddenSets;
  locale: 'de' | 'en';
  limit?: number;
}

export async function buildResults(opts: BuildOptions): Promise<ResultCard[]> {
  const agg = aggregate(opts.preferences);
  const limit = opts.limit ?? config.initialResultLimit;
  const region = opts.filters.region || config.defaultRegion;
  const language = langTag(agg.watchLanguage);

  const mediaTypes: ('movie' | 'tv')[] =
    agg.media === 'movie' ? ['movie'] : agg.media === 'tv' ? ['tv'] : ['movie', 'tv'];

  const cert = certificationFor(region, agg.contentLevel);
  const providers = opts.filters.providers.length ? opts.filters.providers.join('|') : undefined;

  const collected: ResultCard[] = [];

  for (const mediaType of mediaTypes) {
    const runtime = mediaType === 'movie' ? MOVIE_RUNTIME[agg.runtime as 'short' | 'normal' | 'epic'] : undefined;

    // Pull two pages to give the scorer + filters enough to work with.
    for (let page = 1; page <= 2; page++) {
      let res;
      try {
        res = await discover({
          mediaType,
          language,
          region,
          watchRegion: region,
          page,
          withGenres: resolveGenreIds(agg, mediaType) || undefined,
          releaseFrom: agg.releaseFrom,
          releaseTo: agg.releaseTo,
          runtimeLte: runtime && 'lte' in runtime ? runtime.lte : undefined,
          runtimeGte: runtime && 'gte' in runtime ? runtime.gte : undefined,
          voteAverageGte: ratingThreshold(agg.rating),
          withWatchProviders: providers,
          certificationCountry: cert ? region : undefined,
          certificationLte: cert,
          sortBy: agg.notability === 'gem' ? 'vote_average.desc' : 'popularity.desc',
          voteCountGte: agg.notability === 'gem' ? 100 : 80
        });
      } catch {
        break; // stop paging this media type on error; other types/fallback still run
      }

      for (const item of res.results) {
        const filterable = {
          id: item.id,
          mediaType,
          genreIds: item.genre_ids,
          year: yearOf(item),
          runtime: null,
          voteAverage: item.vote_average
        };
        if (!passesHardFilters(filterable, agg, opts.hidden)) continue;

        const matchScore = computeMatchScore(
          {
            genreIds: item.genre_ids,
            voteAverage: item.vote_average,
            popularity: item.popularity,
            voteCount: item.vote_count,
            year: yearOf(item),
            runtime: null,
            mediaType
          },
          agg
        );
        collected.push(toResultCard(item, mediaType, opts.locale, matchScore));
      }
    }
  }

  return dedupe(collected)
    .sort((a, b) => b.matchScore - a.matchScore)
    .slice(0, limit);
}

function certificationFor(region: string, level: ContentLevel): string | undefined {
  if (level === 'any') return undefined;
  const table = CERTIFICATIONS[region];
  if (!table) return undefined;
  const allowed = table[level];
  // certification.lte expects a single ceiling value; use the highest allowed.
  return allowed?.[allowed.length - 1];
}
