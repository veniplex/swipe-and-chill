import { writable, derived, get } from 'svelte/store';
import { browser } from '$app/environment';
import type { Locale } from '$lib/types';
import { dictionaries, DEFAULT_LOCALE, type TranslationKey } from './dictionaries';

const STORAGE_KEY = 'sc:locale';

function detectInitial(): Locale {
  if (!browser) return DEFAULT_LOCALE;
  const stored = localStorage.getItem(STORAGE_KEY) as Locale | null;
  if (stored === 'de' || stored === 'en') return stored;
  return navigator.language?.toLowerCase().startsWith('en') ? 'en' : 'de';
}

export const locale = writable<Locale>(detectInitial());

locale.subscribe((value) => {
  if (browser) {
    localStorage.setItem(STORAGE_KEY, value);
    document.documentElement.lang = value;
  }
});

export function setLocale(next: Locale) {
  locale.set(next);
}

export function toggleLocale() {
  locale.update((l) => (l === 'de' ? 'en' : 'de'));
}

function translate(l: Locale, key: TranslationKey, vars?: Record<string, string | number>): string {
  let str: string = dictionaries[l][key] ?? dictionaries.en[key] ?? key;
  if (vars) {
    for (const [k, v] of Object.entries(vars)) {
      str = str.replace(new RegExp(`\\{${k}\\}`, 'g'), String(v));
    }
  }
  return str;
}

/** Reactive translation helper: `$t('home.local')`. */
export const t = derived(locale, ($locale) => {
  return (key: TranslationKey, vars?: Record<string, string | number>) =>
    translate($locale, key, vars);
});

/** Non-reactive lookup for use outside components. */
export function tx(key: TranslationKey, vars?: Record<string, string | number>) {
  return translate(get(locale), key, vars);
}
