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
    // Pull several pages so the poster wall has enough unique titles to avoid
    // obvious duplicates.
    const pages = await Promise.all([getTrending(lang, 1), getTrending(lang, 2), getTrending(lang, 3)]);
    const seen = new Set<number>();
    const posters: string[] = [];
    for (const res of pages) {
      for (const r of res.results) {
        if (!r.poster_path || seen.has(r.id)) continue;
        seen.add(r.id);
        posters.push(`${IMG}/w342${r.poster_path}`);
      }
    }
    return json({ posters: posters.length ? posters.slice(0, 50) : FALLBACK.map((p) => `${IMG}/w342${p}`) });
  } catch {
    return json({ posters: FALLBACK.map((p) => `${IMG}/w342${p}`) });
  }
};
