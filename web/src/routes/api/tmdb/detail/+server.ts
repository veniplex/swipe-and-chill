import { error } from '@sveltejs/kit';
import { TMDB_DEFAULT_REGION } from '$app/env/private';
import { parseLocale } from '#lib/server/request.ts';
import { yearOf } from '#lib/server/matching/build.ts';
import { getDetail, hasTmdb, imageUrl, languageTag } from '#lib/server/tmdb/client.ts';
import type { TmdbDetail, TmdbVideo } from '#lib/server/tmdb/types.ts';
import type { TitleDetail } from '#lib/types.ts';
import type { RequestHandler } from './$types';

/** Prefers an official trailer in the viewer's language. */
function pickTrailer(videos: TmdbVideo[], locale: string) {
  const rank = (v: TmdbVideo) => (v.iso_639_1 === locale ? 2 : 0) + (v.official ? 1 : 0);
  const [best] = videos.filter((v) => v.site === 'YouTube' && v.type === 'Trailer').sort((a, b) => rank(b) - rank(a));
  return best ? `https://www.youtube.com/watch?v=${best.key}` : null;
}

function certificationOf(d: TmdbDetail, region: string) {
  const movie = d.release_dates?.results.find((r) => r.iso_3166_1 === region)?.release_dates;
  const rating =
    movie?.find((r) => r.certification)?.certification ||
    d.content_ratings?.results.find((r) => r.iso_3166_1 === region)?.rating;
  if (!rating) return null;
  return region === 'DE' ? `FSK ${rating}` : rating;
}

export const GET: RequestHandler = async ({ url, setHeaders }) => {
  if (!hasTmdb()) error(503, 'tmdb_not_configured');
  const mediaType = url.searchParams.get('type') === 'tv' ? 'tv' : 'movie';
  const id = Number(url.searchParams.get('id'));
  if (!Number.isInteger(id) || id <= 0) error(400, 'invalid_title');
  const locale = parseLocale(url.searchParams.get('lang'));
  const region = (url.searchParams.get('region') || TMDB_DEFAULT_REGION).toUpperCase();

  const d = await getDetail(mediaType, id, languageTag(locale)).catch((cause) => {
    console.error('detail failed', cause);
    error(502, 'tmdb_unavailable');
  });
  const title = d.title || d.name || '—';
  const originalTitle = d.original_title || d.original_name;
  const countryNames = new Intl.DisplayNames(locale, { type: 'region' });
  const makers =
    mediaType === 'movie' ? (d.credits?.crew ?? []).filter((c) => c.job === 'Director') : (d.created_by ?? []);
  const streaming = d['watch/providers']?.results[region];

  setHeaders({ 'cache-control': 'public, max-age=3600' });
  return Response.json({
    id,
    mediaType,
    title,
    overview: d.overview,
    posterUrl: imageUrl(d.poster_path, 'w500'),
    backdropUrl: imageUrl(d.backdrop_path, 'w1280'),
    year: yearOf(d),
    rating: Math.round((d.vote_average ?? 0) * 10) / 10,
    runtime: (mediaType === 'movie' ? d.runtime : d.episode_run_time?.[0]) || null,
    genres: (d.genres ?? []).map((g) => g.name).slice(0, 4),
    providers: (streaming?.flatrate ?? []).map((p) => ({
      id: p.provider_id,
      name: p.provider_name,
      logo: imageUrl(p.logo_path, 'w92')
    })),
    watchUrl: streaming?.link ?? null,
    trailerUrl: pickTrailer(d.videos?.results ?? [], locale),
    tmdbUrl: `https://www.themoviedb.org/${mediaType}/${id}`,
    tagline: d.tagline || null,
    voteCount: d.vote_count ?? 0,
    certification: certificationOf(d, region),
    seasons: d.number_of_seasons || null,
    makers: makers.map((m) => m.name).slice(0, 3),
    cast: (d.credits?.cast ?? []).slice(0, 12).map((c) => ({
      id: c.id,
      name: c.name,
      role: c.character,
      photo: imageUrl(c.profile_path, 'w185')
    })),
    originalTitle: originalTitle && originalTitle !== title ? originalTitle : null,
    countries: (d.origin_country ?? []).slice(0, 3).map((code) => countryNames.of(code) ?? code),
    releasedOn: d.release_date || d.first_air_date || null,
    similar: (d.recommendations?.results ?? []).slice(0, 10).map((t) => ({
      id: t.id,
      mediaType,
      title: t.title || t.name || '—',
      posterUrl: imageUrl(t.poster_path, 'w342')
    }))
  } satisfies TitleDetail);
};
