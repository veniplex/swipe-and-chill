import { json } from '@sveltejs/kit';
import { getProviders, hasTmdbCredentials, IMG } from '$lib/server/tmdb/client';
import { config } from '$lib/config';
import type { RequestHandler } from './$types';

// Curated set of the most relevant providers to keep the picker tight & fast.
const PRIORITY = new Set([8, 9, 337, 350, 384, 119, 531, 283, 421, 30, 178, 613]);

export const GET: RequestHandler = async ({ url }) => {
  if (!hasTmdbCredentials()) return json({ providers: [] });
  const region = url.searchParams.get('region') || config.defaultRegion;
  const lang = url.searchParams.get('lang') === 'en' ? 'en-US' : 'de-DE';

  try {
    const res = await getProviders('movie', region, lang);
    const providers = res.results
      .filter((p) => PRIORITY.has(p.provider_id))
      .sort((a, b) => a.display_priority - b.display_priority)
      .map((p) => ({
        id: p.provider_id,
        name: p.provider_name,
        logo: p.logo_path ? `${IMG}/w92${p.logo_path}` : null
      }));
    return json({ providers });
  } catch {
    return json({ providers: [] });
  }
};
