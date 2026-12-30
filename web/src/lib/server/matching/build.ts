/** Builds a deck: merge wishes -> query TMDB -> filter -> score -> sort. */
import type { ContentLevel, Locale, MediaType, Preferences, ResultCard, SessionFilters } from '#lib/types.ts';
import { CERTIFICATIONS, DECK_SIZE, GENRES, LONG_MOVIE_MINUTES, MOVIE_RUNTIME, RATING_THRESHOLD } from '#lib/constants.ts';
import { aggregate, resolveGenreIds, type AggregatedPreferences } from '#lib/matching/aggregate.ts';
import { computeMatchScore } from '#lib/matching/score.ts';
import { dedupe, passesHardFilters, type HiddenSets } from '#lib/matching/filters.ts';
import { discover, imageUrl, languageTag, type DiscoverParams } from '#lib/server/tmdb/client.ts';
import type { TmdbTitle } from '#lib/server/tmdb/types.ts';

/** TMDB has no age ratings for series, so "family" narrows to these TV genres. */
const FAMILY_TV_GENRES = '10751|10762';

export function yearOf(item: Pick<TmdbTitle, 'release_date' | 'first_air_date'>): number | null {
  return Number((item.release_date || item.first_air_date || '').slice(0, 4)) || null;
}

function toCard(item: TmdbTitle, mediaType: MediaType, locale: Locale, matchScore: number): ResultCard {
  const genres = GENRES.filter((g) => item.genre_ids.includes(mediaType === 'movie' ? g.movieId : g.tvId));
  return {
    id: item.id,
    mediaType,
    title: item.title || item.name || '—',
    overview: item.overview,
    posterUrl: imageUrl(item.poster_path, 'w500'),
    backdropUrl: imageUrl(item.backdrop_path, 'w780'),
    year: yearOf(item),
    genres: genres.map((g) => g.label[locale]).slice(0, 3),
    rating: Math.round(item.vote_average * 10) / 10,
    matchScore,
    tmdbUrl: `https://www.themoviedb.org/${mediaType}/${item.id}`
  };
}

/** The TMDB query for one media type. Exported for tests. */
export function buildQuery(
  agg: AggregatedPreferences,
  mediaType: MediaType,
  filters: SessionFilters
): Omit<DiscoverParams, 'page'> {
  const runtime: { gte?: number; lte?: number } = { ...MOVIE_RUNTIME[agg.runtime] };
  if (agg.dealbreakers.has('no_long')) {
    runtime.lte = Math.min(runtime.lte ?? LONG_MOVIE_MINUTES, LONG_MOVIE_MINUTES);
  }
  const family = agg.contentLevel === 'family';
  const gem = agg.notability === 'gem';
  return {
    mediaType,
    language: languageTag(agg.watchLanguage),
    region: filters.region,
    genres: family && mediaType === 'tv' ? FAMILY_TV_GENRES : resolveGenreIds(agg, mediaType) || undefined,
    releaseFrom: agg.dealbreakers.has('no_pre2000') ? Math.max(agg.releaseFrom, 2000) : agg.releaseFrom,
    releaseTo: agg.releaseTo,
    runtimeGte: runtime.gte,
    runtimeLte: runtime.lte,
    ratingGte: RATING_THRESHOLD[agg.rating],
    providers: filters.providers.join('|') || undefined,
    certification: certificationFor(filters.region, agg.contentLevel),
    sortBy: gem ? 'vote_average.desc' : 'popularity.desc',
    voteCountGte: gem ? 100 : 80
  };
}

function certificationFor(region: string, level: ContentLevel) {
  return level === 'any' ? undefined : CERTIFICATIONS[region]?.[level];
}

export interface BuildOptions {
  preferences: Preferences[];
  filters: SessionFilters;
  hidden: HiddenSets;
  locale: Locale;
}

/** Throws when TMDB is unreachable; an empty array means nothing fits. */
export async function buildResults({ preferences, filters, hidden, locale }: BuildOptions): Promise<ResultCard[]> {
  const agg = aggregate(preferences);
  const noSeries = agg.dealbreakers.has('no_series');
  const mediaTypes: MediaType[] = agg.media === 'any' ? (noSeries ? ['movie'] : ['movie', 'tv']) : [agg.media];

  // Two pages per type give the scorer enough to choose from.
  const requests = mediaTypes.flatMap((mediaType) => {
    const query = buildQuery(agg, mediaType, filters);
    return [1, 2].map(async (page) => ({ mediaType, list: await discover({ ...query, page }) }));
  });
  const settled = await Promise.allSettled(requests);
  const lists = settled.filter((r) => r.status === 'fulfilled').map((r) => r.value);
  if (lists.length === 0) throw new Error('TMDB unavailable', { cause: settled[0] });

  const cards = lists.flatMap(({ mediaType, list }) =>
    list.results
      .filter((item) =>
        passesHardFilters({ id: item.id, mediaType, genreIds: item.genre_ids, year: yearOf(item) }, agg, hidden)
      )
      .map((item) => {
        const score = computeMatchScore(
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
        return toCard(item, mediaType, locale, score);
      })
  );

  return dedupe(cards)
    .sort((a, b) => b.matchScore - a.matchScore)
    .slice(0, DECK_SIZE);
}
