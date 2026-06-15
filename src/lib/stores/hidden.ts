/**
 * Local hidden-title store backed by localStorage (guest play). Permanent hides
 * never expire; temporary hides drop off after 24h. Stores full metadata
 * (title + poster) so settings can render real cards. For logged-in users the
 * id/type are mirrored to Supabase.
 */
import { browser } from '$app/environment';
import { get } from 'svelte/store';
import { hiddenKey, type HiddenSets } from '$lib/matching/filters';
import { getSupabase } from '$lib/supabase/client';
import { currentUser } from '$lib/stores/auth';

const PERM_KEY = 'sc:hidden:permanent';
const TEMP_KEY = 'sc:hidden:temporary';
const DAY_MS = 24 * 60 * 60 * 1000;

export interface HiddenItem {
  id: number;
  mediaType: 'movie' | 'tv';
  title: string;
  posterUrl: string | null;
}
type PermEntry = HiddenItem;
type TempEntry = HiddenItem & { expires: number };

export const itemKey = (i: { mediaType: 'movie' | 'tv'; id: number }) => hiddenKey(i.mediaType, i.id);
export const tmdbUrlFor = (i: { mediaType: 'movie' | 'tv'; id: number }) =>
  `https://www.themoviedb.org/${i.mediaType}/${i.id}`;

// Best-effort mirror to Supabase for logged-in users so hides follow the account.
function mirror(table: 'hidden_items' | 'temporary_hidden_items', mediaType: 'movie' | 'tv', id: number) {
  const user = get(currentUser);
  const sb = getSupabase();
  if (!user || !sb) return;
  sb.from(table)
    .upsert({ user_id: user.id, tmdb_id: id, media_type: mediaType })
    .then(undefined, () => {});
}

function unmirror(table: 'hidden_items' | 'temporary_hidden_items', mediaType: 'movie' | 'tv', id: number) {
  const user = get(currentUser);
  const sb = getSupabase();
  if (!user || !sb) return;
  sb.from(table)
    .delete()
    .eq('user_id', user.id)
    .eq('tmdb_id', id)
    .eq('media_type', mediaType)
    .then(undefined, () => {});
}

// Parse + migrate legacy string entries ("movie:123") into objects.
function migrate(raw: string | null): HiddenItem[] {
  if (!raw) return [];
  try {
    const arr = JSON.parse(raw);
    if (!Array.isArray(arr)) return [];
    return arr
      .map((e): HiddenItem | null => {
        if (typeof e === 'string') {
          const [mediaType, id] = e.split(':');
          if (mediaType !== 'movie' && mediaType !== 'tv') return null;
          return { id: Number(id), mediaType, title: e, posterUrl: null };
        }
        if (e && typeof e === 'object' && 'id' in e && 'mediaType' in e) return e as HiddenItem;
        return null;
      })
      .filter((x): x is HiddenItem => Boolean(x));
  } catch {
    return [];
  }
}

function readPerm(): PermEntry[] {
  if (!browser) return [];
  return migrate(localStorage.getItem(PERM_KEY));
}

function readTemp(): TempEntry[] {
  if (!browser) return [];
  const all = migrate(localStorage.getItem(TEMP_KEY)) as TempEntry[];
  const now = Date.now();
  const live = all.filter((e) => (e.expires ?? 0) > now);
  if (live.length !== all.length) localStorage.setItem(TEMP_KEY, JSON.stringify(live));
  return live;
}

export function getHiddenSets(): HiddenSets {
  return {
    permanent: new Set(readPerm().map(itemKey)),
    temporary: new Set(readTemp().map(itemKey))
  };
}

export function hidePermanent(item: HiddenItem) {
  if (!browser) return;
  const list = readPerm().filter((e) => itemKey(e) !== itemKey(item));
  list.push(item);
  localStorage.setItem(PERM_KEY, JSON.stringify(list));
  mirror('hidden_items', item.mediaType, item.id);
}

export function hideTemporary(item: HiddenItem) {
  if (!browser) return;
  const list = readTemp().filter((e) => itemKey(e) !== itemKey(item));
  list.push({ ...item, expires: Date.now() + DAY_MS });
  localStorage.setItem(TEMP_KEY, JSON.stringify(list));
  mirror('temporary_hidden_items', item.mediaType, item.id);
}

export function unhidePermanent(key: string) {
  if (!browser) return;
  const entry = readPerm().find((e) => itemKey(e) === key);
  localStorage.setItem(PERM_KEY, JSON.stringify(readPerm().filter((e) => itemKey(e) !== key)));
  if (entry) unmirror('hidden_items', entry.mediaType, entry.id);
}

export function unhideTemporary(key: string) {
  if (!browser) return;
  const entry = readTemp().find((e) => itemKey(e) === key);
  localStorage.setItem(TEMP_KEY, JSON.stringify(readTemp().filter((e) => itemKey(e) !== key)));
  if (entry) unmirror('temporary_hidden_items', entry.mediaType, entry.id);
}

export function clearPermanent() {
  if (!browser) return;
  localStorage.removeItem(PERM_KEY);
}

export function clearTemporary() {
  if (!browser) return;
  localStorage.removeItem(TEMP_KEY);
}

export function listPermanent(): HiddenItem[] {
  return readPerm();
}

export function listTemporary(): HiddenItem[] {
  return readTemp();
}
