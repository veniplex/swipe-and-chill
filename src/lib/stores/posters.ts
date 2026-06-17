/**
 * Global media-asset cache. On app start we fetch the trending posters (used by
 * both the poster-wall background and the loading carousel) and the streaming
 * provider logos, then warm them into the browser image cache so every
 * downstream screen renders instantly. Speed is the priority: one network
 * round-trip on the home page primes everything that follows.
 */
import { browser } from '$app/environment';
import { writable, get } from 'svelte/store';
import { locale } from '$lib/i18n';
import { config } from '$lib/config';

export interface StreamingProvider {
  id: number;
  name: string;
  logo: string | null;
}

export const trendingPosters = writable<string[]>([]);
export const streamingProviders = writable<StreamingProvider[]>([]);

let postersStarted = false;
const providersStarted = new Set<string>();

/**
 * A stable per-day seed (days since the Unix epoch). Used so the poster wall is
 * randomised once per calendar day but identical across reloads within that day.
 */
export function dailySeed(): number {
  return Math.floor(Date.now() / 86_400_000);
}

function warmImages(urls: (string | null)[]) {
  for (const src of urls) {
    if (!src) continue;
    const img = new Image();
    img.decoding = 'async';
    img.src = src;
  }
}

export async function preloadPosters() {
  if (!browser || postersStarted) return;
  postersStarted = true;
  try {
    const lang = get(locale);
    const res = await fetch(`/api/tmdb/trending?lang=${lang}`);
    const data = await res.json();
    const posters: string[] = data.posters ?? [];
    trendingPosters.set(posters);
    warmImages(posters);
  } catch {
    /* carousel / wall fall back to skeletons */
  }
}

export async function preloadProviders(region: string = config.defaultRegion) {
  if (!browser) return;
  const lang = get(locale);
  const key = `${region}:${lang}`;
  if (providersStarted.has(key)) return;
  providersStarted.add(key);
  try {
    const res = await fetch(`/api/tmdb/providers?region=${region}&lang=${lang}`);
    const data = await res.json();
    const providers: StreamingProvider[] = data.providers ?? [];
    streamingProviders.set(providers);
    warmImages(providers.map((p) => p.logo));
  } catch {
    /* picker falls back to its own fetch */
  }
}

/**
 * Warm every media asset the app needs after the home page. Trending posters
 * (background + loading carousel) and provider logos are fetched in parallel and
 * pushed into the browser cache so later screens never wait on the network.
 */
export function preloadAll() {
  void preloadPosters();
  void preloadProviders();
}

export function getPosters(): string[] {
  return get(trendingPosters);
}
