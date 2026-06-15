import { json, error } from '@sveltejs/kit';
import { getDetailWithProviders, hasTmdbCredentials, IMG } from '$lib/server/tmdb/client';
import { GENRES } from '$lib/constants';
import { config } from '$lib/config';
import type { RequestHandler } from './$types';

const langTag = (l: string) => (l === 'en' ? 'en-US' : 'de-DE');

/** Full title detail incl. this region's streaming providers, for the DetailSheet. */
export const GET: RequestHandler = async ({ url }) => {
  if (!hasTmdbCredentials()) throw error(503, 'TMDB not configured');
  const type = url.searchParams.get('type') === 'tv' ? 'tv' : 'movie';
  const id = Number(url.searchParams.get('id'));
  if (!Number.isFinite(id) || id <= 0) throw error(400, 'id required');
  const region = (url.searchParams.get('region') || config.defaultRegion).toUpperCase();
  const locale = url.searchParams.get('lang') === 'en' ? 'en' : 'de';

  try {
    const d = await getDetailWithProviders(type, id, langTag(locale));
    const runtime = type === 'movie' ? d.runtime ?? null : d.episode_run_time?.[0] ?? null;
    const year = Number((d.release_date || d.first_air_date || '').slice(0, 4)) || null;
    const genres = (d.genres ?? []).map((g) => g.name).slice(0, 4);

    const flatrate = d['watch/providers']?.results?.[region]?.flatrate ?? [];
    const providers = flatrate.map((p) => ({
      id: p.provider_id,
      name: p.provider_name,
      logo: p.logo_path ? `${IMG}/w92${p.logo_path}` : null
    }));

    return json({
      id,
      mediaType: type,
      title: d.title || d.name || '—',
      overview: d.overview,
      posterUrl: d.poster_path ? `${IMG}/w500${d.poster_path}` : null,
      backdropUrl: d.backdrop_path ? `${IMG}/w780${d.backdrop_path}` : null,
      year,
      rating: Math.round((d.vote_average ?? 0) * 10) / 10,
      runtime,
      genres: genres.length ? genres : GENRES.filter((g) => d.genre_ids?.includes(g.movieId)).map((g) => g.label[locale]).slice(0, 3),
      providers,
      tmdbUrl: `https://www.themoviedb.org/${type}/${id}`
    });
  } catch {
    throw error(502, 'TMDB detail failed');
  }
};
