/**
 * Global trending-poster cache for the loading carousel. Fetched once on app
 * start and warmed into the browser image cache so the carousel shows instantly.
 */
import { browser } from '$app/environment';
import { writable, get } from 'svelte/store';
import { locale } from '$lib/i18n';

export const trendingPosters = writable<string[]>([]);
let started = false;

export async function preloadPosters() {
  if (!browser || started) return;
  started = true;
  try {
    const lang = get(locale);
    const res = await fetch(`/api/tmdb/trending?lang=${lang}`);
    const data = await res.json();
    const posters: string[] = data.posters ?? [];
    trendingPosters.set(posters);
    // Warm the browser cache so images are ready before the carousel renders.
    for (const src of posters) {
      const img = new Image();
      img.src = src;
    }
  } catch {
    /* carousel falls back to skeletons */
  }
}

export function getPosters(): string[] {
  return get(trendingPosters);
}
