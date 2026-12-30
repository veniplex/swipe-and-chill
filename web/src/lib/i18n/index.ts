import { page } from '$app/state';
import { refreshAll } from '$app/navigation';
import type { Locale } from '#lib/types.ts';
import { dictionaries, type TranslationKey } from './dictionaries.ts';

/** The locale of this request (server) or of this page (browser). Reactive. */
export const getLocale = (): Locale => page.data.locale ?? 'de';

/** Reactive translation: `t('home.local')`. */
export function t(key: TranslationKey, vars: Record<string, string | number> = {}): string {
  const text: string = dictionaries[getLocale()][key];
  return text.replace(/\{(\w+)\}/g, (match, name) => String(vars[name] ?? match));
}

export async function setLocale(locale: Locale) {
  document.cookie = `locale=${locale}; path=/; max-age=31536000; samesite=lax`;
  document.documentElement.lang = locale;
  await refreshAll();
}
