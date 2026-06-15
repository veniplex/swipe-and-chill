/**
 * In-memory cache + prefetch for TMDB detail (used by the DetailSheet). Lets the
 * sheet open instantly for items whose detail was prefetched while swiping.
 */
import { browser } from '$app/environment';
import { get } from 'svelte/store';
import { locale } from '$lib/i18n';
import { config } from '$lib/config';

export interface ItemDetail {
  id: number;
  mediaType: 'movie' | 'tv';
  title: string;
  overview: string;
  posterUrl: string | null;
  backdropUrl: string | null;
  year: number | null;
  rating: number;
  runtime: number | null;
  genres: string[];
  providers: { id: number; name: string; logo: string | null }[];
  tmdbUrl: string;
}

const cache = new Map<string, ItemDetail>();
const inflight = new Map<string, Promise<ItemDetail | null>>();

const key = (type: 'movie' | 'tv', id: number) => `${type}:${id}`;

export async function fetchDetail(type: 'movie' | 'tv', id: number): Promise<ItemDetail | null> {
  if (!browser) return null;
  const k = key(type, id);
  const cached = cache.get(k);
  if (cached) return cached;
  const pending = inflight.get(k);
  if (pending) return pending;

  const p = (async () => {
    try {
      const lang = get(locale);
      const res = await fetch(`/api/tmdb/detail?type=${type}&id=${id}&lang=${lang}&region=${config.defaultRegion}`);
      if (!res.ok) return null;
      const data = (await res.json()) as ItemDetail;
      cache.set(k, data);
      return data;
    } catch {
      return null;
    } finally {
      inflight.delete(k);
    }
  })();
  inflight.set(k, p);
  return p;
}

/** Fire-and-forget prefetch (detail + poster warm) for upcoming items. */
export function prefetchDetail(item: { id: number; mediaType: 'movie' | 'tv'; posterUrl?: string | null }) {
  if (!browser) return;
  void fetchDetail(item.mediaType, item.id);
  if (item.posterUrl) {
    const img = new Image();
    img.src = item.posterUrl;
  }
}

export function getCachedDetail(type: 'movie' | 'tv', id: number): ItemDetail | null {
  return cache.get(key(type, id)) ?? null;
}
