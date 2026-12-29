import { defineEnvVars } from '@sveltejs/kit/env';

const text =
  (fallback = '') =>
  (value: string | undefined) =>
    value?.trim() || fallback;

/**
 * Every variable is optional so the app always starts: without TMDB there are
 * no titles, without Supabase there are no rooms and no account.
 */
export const variables = defineEnvVars({
  PUBLIC_SITE_URL: {
    public: true,
    description: 'Public origin, used in invite and share links.',
    schema: text('https://swipeandchill.veniplex.dev')
  },
  PUBLIC_SUPABASE_URL: { public: true, schema: text() },
  PUBLIC_SUPABASE_ANON_KEY: {
    public: true,
    description: 'Supabase publishable key (safe in the browser).',
    schema: text()
  },
  PUBLIC_GOOGLE_SIGN_IN: {
    public: true,
    description: 'Set to "true" once Google is enabled as a provider in Supabase.',
    schema: (value) => value === 'true'
  },
  SUPABASE_SECRET_KEY: { description: 'Server-only key for rooms and account deletion.', schema: text() },
  SUPABASE_SERVICE_ROLE_KEY: { description: 'Legacy fallback for SUPABASE_SECRET_KEY.', schema: text() },
  TMDB_READ_ACCESS_TOKEN: { schema: text() },
  TMDB_API_KEY: { schema: text() },
  TMDB_API_BASE: {
    description: 'Only for development: points at scripts/tmdb-stub.mjs.',
    schema: text('https://api.themoviedb.org/3')
  },
  TMDB_DEFAULT_REGION: { schema: text('DE') }
});
