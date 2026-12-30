import { error } from '@sveltejs/kit';
import { TMDB_DEFAULT_REGION } from '$app/env/private';
import { MAX_PLAYERS } from '#lib/constants.ts';
import { buildResults } from '#lib/server/matching/build.ts';
import { parseFilters, parseLocale, parsePreferences, parseTitleKeys, readBody } from '#lib/server/request.ts';
import { hasTmdb } from '#lib/server/tmdb/client.ts';
import type { RequestHandler } from './$types';

/** The deck for a round on one device. */
export const POST: RequestHandler = async ({ request }) => {
  if (!hasTmdb()) error(503, 'tmdb_not_configured');
  const body = await readBody(request);
  if (!Array.isArray(body.preferences) || body.preferences.length === 0) error(400, 'preferences_required');
  try {
    const results = await buildResults({
      preferences: body.preferences.slice(0, MAX_PLAYERS).map(parsePreferences),
      filters: parseFilters(body.filters, TMDB_DEFAULT_REGION),
      hidden: { permanent: new Set(parseTitleKeys(body.hidden)), temporary: new Set() },
      locale: parseLocale(body.locale)
    });
    return Response.json({ results });
  } catch (cause) {
    console.error('deck failed', cause);
    error(502, 'tmdb_unavailable');
  }
};
