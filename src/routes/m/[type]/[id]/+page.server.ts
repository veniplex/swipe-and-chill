import { error } from '@sveltejs/kit';
import { getDetail, hasTmdbCredentials, IMG } from '$lib/server/tmdb/client';
import type { PageServerLoad } from './$types';

/** Server-rendered so social crawlers read the Open Graph meta for unfurls. */
export const load: PageServerLoad = async ({ params, url, setHeaders }) => {
  const type = params.type === 'tv' ? 'tv' : 'movie';
  const id = Number(params.id);
  if (!Number.isFinite(id) || id <= 0) throw error(404, 'Not found');
  const score = Number(url.searchParams.get('s')) || null;

  if (!hasTmdbCredentials()) {
    return {
      type,
      id,
      score,
      title: 'Swipe&Chill',
      overview: '',
      posterUrl: null as string | null,
      backdropUrl: null as string | null,
      year: null as number | null,
      rating: 0,
      tmdbUrl: `https://www.themoviedb.org/${type}/${id}`
    };
  }

  try {
    const d = await getDetail(type, id, 'en-US');
    setHeaders({ 'cache-control': 'public, max-age=3600' });
    return {
      type,
      id,
      score,
      title: d.title || d.name || 'Swipe&Chill',
      overview: d.overview ?? '',
      posterUrl: d.poster_path ? `${IMG}/w500${d.poster_path}` : null,
      backdropUrl: d.backdrop_path ? `${IMG}/w1280${d.backdrop_path}` : null,
      year: Number((d.release_date || d.first_air_date || '').slice(0, 4)) || null,
      rating: Math.round((d.vote_average ?? 0) * 10) / 10,
      tmdbUrl: `https://www.themoviedb.org/${type}/${id}`
    };
  } catch {
    throw error(404, 'Not found');
  }
};
