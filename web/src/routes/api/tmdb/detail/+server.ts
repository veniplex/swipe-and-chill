import { error } from '@sveltejs/kit';
import { TMDB_DEFAULT_REGION } from '$app/env/private';
import { parseLocale } from '#lib/server/request.ts';
import { yearOf } from '#lib/server/matching/build.ts';
import { getDetail, hasTmdb, imageUrl, languageTag } from '#lib/server/tmdb/client.ts';
import type { TmdbVideo } from '#lib/server/tmdb/types.ts';
import type { TitleDetail } from '#lib/types.ts';
import type { RequestHandler } from './$types';

/** Prefers an official trailer in the viewer's language. */
function pickTrailer(videos: TmdbVideo[], locale: string) {
  const rank = (v: TmdbVideo) => (v.iso_639_1 === locale ? 2 : 0) + (v.official ? 1 : 0);
  const [best] = videos.filter((v) => v.site === 'YouTube' && v.type === 'Trailer').sort((a, b) => rank(b) - rank(a));
  return best ? `https://www.youtube.com/watch?v=${best.key}` : null;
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
  const streaming = d['watch/providers']?.results[region];

  setHeaders({ 'cache-control': 'public, max-age=3600' });
  return Response.json({
    id,
    mediaType,
    title: d.title || d.name || '—',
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
    tmdbUrl: `https://www.themoviedb.org/${mediaType}/${id}`
  } satisfies TitleDetail);
};
