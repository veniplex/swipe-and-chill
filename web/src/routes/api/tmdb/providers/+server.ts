import { error } from '@sveltejs/kit';
import { TMDB_DEFAULT_REGION } from '$app/env/private';
import { parseLocale } from '#lib/server/request.ts';
import { getProviders, hasTmdb, imageUrl, languageTag } from '#lib/server/tmdb/client.ts';
import type { StreamingProvider } from '#lib/types.ts';
import type { RequestHandler } from './$types';

/** TMDB lists over a hundred services per country; the picker shows the big ones. */
const SHOWN = new Set([8, 9, 337, 350, 384, 1899, 119, 531, 283, 421, 30, 178, 613]);

export const GET: RequestHandler = async ({ url, setHeaders }) => {
  if (!hasTmdb()) error(503, 'tmdb_not_configured');
  const region = (url.searchParams.get('region') || TMDB_DEFAULT_REGION).toUpperCase();
  const language = languageTag(parseLocale(url.searchParams.get('lang')));
  const { results } = await getProviders(region, language).catch((cause) => {
    console.error('providers failed', cause);
    error(502, 'tmdb_unavailable');
  });
  const providers: StreamingProvider[] = results
    .filter((p) => SHOWN.has(p.provider_id))
    .sort((a, b) => a.display_priority - b.display_priority)
    .map((p) => ({ id: p.provider_id, name: p.provider_name, logo: imageUrl(p.logo_path, 'w92') }));
  setHeaders({ 'cache-control': 'public, max-age=86400' });
  return Response.json({ providers });
};
