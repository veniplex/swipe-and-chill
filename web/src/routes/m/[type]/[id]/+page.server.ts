import { error } from '@sveltejs/kit';
import { yearOf } from '#lib/server/matching/build.ts';
import { getDetail, hasTmdb, imageUrl, languageTag } from '#lib/server/tmdb/client.ts';
import type { PageServerLoad } from './$types';

/** A shared match. Server-rendered, so messengers can read the preview. */
export const load: PageServerLoad = async ({ params, url, parent, setHeaders }) => {
  const id = Number(params.id);
  const type = params.type;
  if ((type !== 'movie' && type !== 'tv') || !Number.isInteger(id) || !hasTmdb()) error(404, 'not_found');
  const { locale } = await parent();
  const d = await getDetail(type, id, languageTag(locale)).catch(() => error(404, 'not_found'));
  const score = Number(url.searchParams.get('s'));
  setHeaders({ 'cache-control': 'private, max-age=600' });
  return {
    path: `/m/${type}/${id}`,
    score: score > 0 && score <= 100 ? Math.round(score) : null,
    title: d.title || d.name || 'Swipe&Chill',
    overview: d.overview,
    posterUrl: imageUrl(d.poster_path, 'w500'),
    backdropUrl: imageUrl(d.backdrop_path, 'w1280'),
    year: yearOf(d),
    rating: d.vote_average,
    tmdbUrl: `https://www.themoviedb.org/${type}/${id}`
  };
};
