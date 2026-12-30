import { defineEnvVars } from '@sveltejs/kit/env';

const text =
  (fallback = '') =>
  (value: string | undefined) =>
    value?.trim() || fallback;

/**
 * Every variable is optional so the app always starts: without TMDB there are
 * no titles, without Firebase there are no rooms and no account.
 */
export const variables = defineEnvVars({
  PUBLIC_SITE_URL: {
    public: true,
    description: 'Public origin, used in invite and share links.',
    schema: text('https://swipeandchill.veniplex.dev')
  },
  PUBLIC_FIREBASE_API_KEY: { public: true, description: 'Identifies the project, not a secret.', schema: text() },
  PUBLIC_FIREBASE_AUTH_DOMAIN: { public: true, description: 'Where the sign-in runs, see .env.example.', schema: text() },
  PUBLIC_FIREBASE_PROJECT_ID: { public: true, schema: text() },
  PUBLIC_FIREBASE_APP_ID: { public: true, schema: text() },
  PUBLIC_FIREBASE_EMULATOR: {
    public: true,
    description: 'Only for development: "true" uses the local Firebase emulators.',
    schema: (value) => value === 'true'
  },
  FIREBASE_SERVICE_ACCOUNT: { description: 'Service account key (JSON) for rooms and account deletion.', schema: text() },
  TMDB_READ_ACCESS_TOKEN: { schema: text() },
  TMDB_API_KEY: { schema: text() },
  TMDB_API_BASE: {
    description: 'Only for development: points at scripts/tmdb-stub.mjs.',
    schema: text('https://api.themoviedb.org/3')
  },
  TMDB_DEFAULT_REGION: { schema: text('DE') }
});
