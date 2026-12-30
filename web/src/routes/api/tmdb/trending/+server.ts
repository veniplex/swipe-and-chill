import { parseLocale } from '#lib/server/request.ts';
import { getTrending, hasTmdb, imageUrl, languageTag } from '#lib/server/tmdb/client.ts';
import type { RequestHandler } from './$types';

/** Posters for the wall. Decoration only, so failures return an empty list. */
export const GET: RequestHandler = async ({ url, setHeaders }) => {
  if (!hasTmdb()) return Response.json({ posters: [] });
  const language = languageTag(parseLocale(url.searchParams.get('lang')));
  const pages = await Promise.allSettled([1, 2].map((page) => getTrending(language, page)));
  const paths = pages.flatMap((p) => (p.status === 'fulfilled' ? p.value.results : [])).map((t) => t.poster_path);
  const posters = [...new Set(paths)].flatMap((path) => imageUrl(path, 'w342') ?? []);
  if (posters.length) setHeaders({ 'cache-control': 'public, max-age=3600' });
  return Response.json({ posters });
};
