import { json } from '@sveltejs/kit';
import { config } from '$lib/config';
import type { RequestHandler } from './$types';

/** Cached GitHub star count. Falls back to null so the UI can degrade to a plain link. */
let cache: { stars: number; at: number } | null = null;
const TTL = 10 * 60 * 1000;

export const GET: RequestHandler = async ({ fetch }) => {
  if (cache && Date.now() - cache.at < TTL) {
    return json({ stars: cache.stars });
  }
  try {
    const res = await fetch(`https://api.github.com/repos/${config.githubRepo}`, {
      headers: { accept: 'application/vnd.github+json' }
    });
    if (!res.ok) return json({ stars: null });
    const data = await res.json();
    const stars = typeof data.stargazers_count === 'number' ? data.stargazers_count : null;
    if (stars != null) cache = { stars, at: Date.now() };
    return json({ stars });
  } catch {
    return json({ stars: null });
  }
};
