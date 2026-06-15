import { json } from '@sveltejs/kit';
import { getTrending, hasTmdbCredentials, IMG } from '$lib/server/tmdb/client';
import type { RequestHandler } from './$types';

// Static fallback posters (TMDB paths) so the loading carousel never looks empty.
const FALLBACK = [
  '/qJ2tW6WMUDux911r6m7haRef0WH.jpg',
  '/9O7gLzmreU0nGkIB6K3BsJbzvNv.jpg',
  '/74xTEgt7R36Fpooo50r9T25onhq.jpg'
];

export const GET: RequestHandler = async ({ url }) => {
  const lang = url.searchParams.get('lang') === 'en' ? 'en-US' : 'de-DE';
  if (!hasTmdbCredentials()) {
    return json({ posters: FALLBACK.map((p) => `${IMG}/w342${p}`) });
  }
  try {
    const res = await getTrending(lang);
    const posters = res.results
      .filter((r) => r.poster_path)
      .slice(0, 14)
      .map((r) => `${IMG}/w342${r.poster_path}`);
    return json({ posters: posters.length ? posters : FALLBACK.map((p) => `${IMG}/w342${p}`) });
  } catch {
    return json({ posters: FALLBACK.map((p) => `${IMG}/w342${p}`) });
  }
};
