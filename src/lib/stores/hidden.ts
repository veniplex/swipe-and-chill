/**
 * Local hidden-title store backed by localStorage (guest play). Permanent hides
 * never expire; temporary hides drop off after 24h. For logged-in users these
 * mirror to Supabase elsewhere, but local storage keeps guests fully functional.
 */
import { browser } from '$app/environment';
import { hiddenKey, type HiddenSets } from '$lib/matching/filters';

const PERM_KEY = 'sc:hidden:permanent';
const TEMP_KEY = 'sc:hidden:temporary';
const DAY_MS = 24 * 60 * 60 * 1000;

type TempEntry = { key: string; expires: number };

function readPerm(): string[] {
  if (!browser) return [];
  try {
    return JSON.parse(localStorage.getItem(PERM_KEY) || '[]');
  } catch {
    return [];
  }
}

function readTemp(): TempEntry[] {
  if (!browser) return [];
  try {
    const all: TempEntry[] = JSON.parse(localStorage.getItem(TEMP_KEY) || '[]');
    const now = Date.now();
    const live = all.filter((e) => e.expires > now);
    if (live.length !== all.length) localStorage.setItem(TEMP_KEY, JSON.stringify(live));
    return live;
  } catch {
    return [];
  }
}

export function getHiddenSets(): HiddenSets {
  return {
    permanent: new Set(readPerm()),
    temporary: new Set(readTemp().map((e) => e.key))
  };
}

export function hidePermanent(mediaType: 'movie' | 'tv', id: number) {
  if (!browser) return;
  const set = new Set(readPerm());
  set.add(hiddenKey(mediaType, id));
  localStorage.setItem(PERM_KEY, JSON.stringify([...set]));
}

export function hideTemporary(mediaType: 'movie' | 'tv', id: number) {
  if (!browser) return;
  const entries = readTemp();
  entries.push({ key: hiddenKey(mediaType, id), expires: Date.now() + DAY_MS });
  localStorage.setItem(TEMP_KEY, JSON.stringify(entries));
}

export function unhidePermanent(key: string) {
  if (!browser) return;
  localStorage.setItem(PERM_KEY, JSON.stringify(readPerm().filter((k) => k !== key)));
}

export function clearTemporary() {
  if (!browser) return;
  localStorage.removeItem(TEMP_KEY);
}

export function listPermanent(): string[] {
  return readPerm();
}
