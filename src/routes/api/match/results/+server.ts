import { json, error } from '@sveltejs/kit';
import { buildResults } from '$lib/server/matching/build';
import { hasTmdbCredentials } from '$lib/server/tmdb/client';
import type { Preferences, SessionFilters } from '$lib/types';
import type { RequestHandler } from './$types';

interface Body {
  preferences: Preferences[];
  filters: SessionFilters;
  hidden?: { permanent: string[]; temporary: string[] };
  locale?: 'de' | 'en';
}

export const POST: RequestHandler = async ({ request }) => {
  if (!hasTmdbCredentials()) {
    throw error(503, 'TMDB not configured');
  }

  let body: Body;
  try {
    body = await request.json();
  } catch {
    throw error(400, 'Invalid body');
  }

  if (!Array.isArray(body.preferences) || body.preferences.length === 0) {
    throw error(400, 'preferences required');
  }

  const results = await buildResults({
    preferences: body.preferences,
    filters: body.filters ?? { providers: [], region: 'DE' },
    hidden: {
      permanent: new Set(body.hidden?.permanent ?? []),
      temporary: new Set(body.hidden?.temporary ?? [])
    },
    locale: body.locale ?? 'de'
  });

  return json({ results });
};
