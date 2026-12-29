import type { Locale } from '#lib/types.ts';

/** The saved choice wins, then the browser language; German is the default. */
export function resolveLocale(saved: string | undefined, acceptLanguage: string | null): Locale {
  if (saved === 'de' || saved === 'en') return saved;
  const first = acceptLanguage?.split(',')[0]?.trim().toLowerCase();
  if (!first || first === '*' || first.startsWith('de')) return 'de';
  return 'en';
}
