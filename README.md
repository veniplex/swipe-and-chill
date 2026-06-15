# Swipe&Chill

Find a film or series everyone agrees on — fast, cinematic, and fun. One or
several people answer a few quick preference questions, then swipe Tinder-style
until there's a match.

**Live:** https://swipeandchill.veniplex.dev

Netflix × Tinder × Letterboxd — cleaner, faster, more playful.

## Features

- **Instant entry** on `/` — no landing page, no footer. Start a local game,
  create a public room, or join by code.
- **Local matcher** — set preferences per player, then one person swipes for the
  group. Right = it's a match (ends the game), left = not tonight (hidden 24h),
  hide button = already seen (hidden permanently).
- **Public rooms** with Supabase Realtime — invite link + 6-char code, up to 6
  players, host starts, everyone swipes the same deck in the same order. A title
  everyone swipes right becomes the match; otherwise the top 3 by votes show as a
  *close match*.
- **Transparent MatchScore** (0–100) on every card from a pure, unit-tested
  scoring engine (genre/mood/rating/popularity/notability/release/runtime fit).
- **Preferences**: vibe/mood, media type, genres, runtime, release range slider,
  content level, watch language, notability, rating, streaming providers (hard
  filter), dealbreakers, and a chaos "surprise me" mode.
- **Google sign-in** (optional) to save profile, providers, history, and hidden
  titles. Guests work fully without an account.
- **DE / EN** i18n, cinematic dark UI, reduced-motion support, lazy posters.

## Tech stack

SvelteKit 2 · Svelte 5 (runes) · TailwindCSS v4 · TypeScript · Supabase
(Auth + Postgres + Realtime) · TMDB · Vercel (adapter + Analytics + Speed
Insights).

All TMDB requests run server-side — secrets never reach the client.

## Getting started

```bash
npm install
cp .env.example .env   # fill in Supabase + TMDB credentials
npm run dev
```

The local matcher works as soon as TMDB credentials are set. Rooms and sign-in
additionally need Supabase configured.

### Scripts

| Command | Description |
| --- | --- |
| `npm run dev` | Start the dev server |
| `npm run build` | Production build (Vercel adapter) |
| `npm run check` | Type-check with `svelte-check` |
| `npm run test` | Run the matching unit tests (Vitest) |

## Environment variables

See [`.env.example`](./.env.example). TMDB keys and the Supabase **secret key**
(`SUPABASE_SECRET_KEY`, the modern `sb_secret_…` key from Dashboard → Project
Settings → API Keys → Secret keys) are **server-only**; only `PUBLIC_*` values
reach the browser. The legacy `SUPABASE_SERVICE_ROLE_KEY` is still accepted as a
fallback. Rooms and any server-side writes on behalf of guests need this key set
in **all** Vercel environments (Production, Preview, Development).

## Supabase

Apply the single consolidated migration on a fresh database:

```bash
supabase db push   # or paste supabase/migrations/0001_init.sql into the SQL editor
```

`0001_init.sql` creates the schema + indexes, triggers (auto profile on signup,
expiry cleanup), Row Level Security policies, **and the table GRANTs** the API
roles need. The GRANTs are essential — without them every request fails with
`permission denied for table …` (a privilege error, not RLS) for both the
service-role/secret key and authenticated users.

Rooms expire after 24h — schedule `select public.cleanup_expired();` via pg_cron.
Configure Google as an auth provider and add `<site>/auth/callback` as a redirect
URL.

### Auto-applying migrations

`.github/workflows/supabase-migrations.yml` runs `supabase db push` on every push
to `main` that touches `supabase/migrations/**`. Add two repo secrets:

- `SUPABASE_ACCESS_TOKEN` — a personal access token (Account → Access Tokens)
- `SUPABASE_DB_PASSWORD` — the project's database password

(The project ref `ghyvtfotlypkgcgeqlab` is set in the workflow.)

## PWA & icons

The app is installable (`static/manifest.webmanifest` + `src/service-worker.ts`).
Regenerate the icon set with `node scripts/gen-icons.mjs`.

## Matching engine

The scoring logic lives in [`src/lib/matching`](./src/lib/matching)
(`aggregate.ts`, `score.ts`, `filters.ts`) — pure and deterministic, covered by
`matching.spec.ts`. Result building (TMDB queries + filtering + scoring) is
server-only in `src/lib/server/matching/build.ts`.
