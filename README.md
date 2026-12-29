# Swipe&Chill

Find a film or series everyone agrees on. Everybody answers a few quick
questions, then you swipe until there is a match: together on one device, or in
a room where everyone swipes on their own, in the browser or in the iOS app.

| Folder | What |
| --- | --- |
| [`web/`](./web) | Web app and the API both apps use (SvelteKit, Vercel) |
| [`ios/`](./ios) | iPhone and iPad app (SwiftUI, iOS 26+) |
| [`supabase/`](./supabase) | Database, sign-in and email templates for both |

[`PRODUCT.md`](./PRODUCT.md) and [`DESIGN.md`](./DESIGN.md) describe what the
product is and how it looks.

## How it fits together

- **One account.** Both apps sign in to the same Supabase project with a 6-digit
  email code (Google is optional). Matches, streaming services, seen and skipped
  titles belong to the account. What a guest collected moves into the account on
  the first sign-in. Playing never requires an account.
- **One API.** TMDB requests, matching and rooms run in `web/src/routes/api`. The
  iOS app calls the same endpoints, so a room can mix browsers and iPhones.
- **Rooms.** The server decides everything and pings the players through a
  Supabase Realtime broadcast; clients then fetch the state, and poll as a
  fallback. The room tables are closed to the public key.
- **Matching.** `web/src/lib/matching` is a pure, unit-tested scoring engine.

## Run it locally

You need Node 22.17+, Docker for Supabase, and Xcode 26+ for the iOS app.

```bash
npx supabase start          # in the repo root: database, sign-in, mailbox
cd web
npm install
cp .env.example .env        # fill in; `npx supabase status` prints the keys
npm run dev                 # http://localhost:5173
```

No TMDB token yet? Run `npm run dev:tmdb-stub` next to it and set
`TMDB_API_BASE` as described in `.env.example`. It serves a few sample titles.

Sign-in codes do not leave your computer: read them in the local mailbox at
http://localhost:54324.

For iOS, open `ios/SwipeAndChill.xcodeproj` and run the `SwipeAndChill` scheme in
a simulator. The Debug configuration talks to the local servers above. For a real
iPhone, put your team and your Mac's address into `ios/Config/Debug.local.xcconfig`
(not in git):

```
DEVELOPMENT_TEAM = ABCDE12345
API_BASE_URL = http:/$()/192.168.1.20:5173
SUPABASE_URL = http:/$()/192.168.1.20:54321
```

and start the web app with `npm run dev -- --host`.

| Check | Command |
| --- | --- |
| Web types | `npm run check` in `web/` |
| Web tests | `npm test` in `web/` |
| iOS tests | ⌘U in Xcode |

## Go live

**Supabase**

1. Apply the migrations: `npx supabase link`, then `npx supabase db push`.
   `0002_shared_account.sql` is required by both apps.
2. Authentication → Email templates: use `supabase/templates/code.html` for
   *Magic Link* and *Confirm signup*. The default templates send a link, but the
   apps ask for the code. Set the OTP length to 6.
3. Authentication → SMTP: add your own mail server. The built-in one only sends a
   few mails per hour.
4. Authentication → URL configuration: allow `https://<site>/auth/callback` and
   `swipeandchill://auth-callback`. Only Google sign-in needs them.
5. Rooms expire after 24 hours. Schedule `select public.cleanup_expired();` with
   pg_cron to delete them.

**Vercel**

Set the project's Root Directory to `web` and add the variables from
[`web/.env.example`](./web/.env.example) to all environments. The Supabase secret
key and the TMDB token stay on the server; only `PUBLIC_*` values reach the
browser.

**App Store**

1. Create `ios/Config/Release.local.xcconfig` (not in git) with
   `DEVELOPMENT_TEAM`, `SUPABASE_URL` and `SUPABASE_ANON_KEY`, the same public
   values as on Vercel. The API address is in `Release.xcconfig`.
2. Archive in Xcode.
3. `GOOGLE_SIGN_IN = YES` shows the Google button. App Review guideline 4.8 then
   also asks for an equivalent such as Sign in with Apple, which is not built yet.

Invite links open the website. To have them open the app directly, the site needs
an `apple-app-site-association` file with your team ID and the app the matching
Associated Domains entitlement.

## Data

Titles and images come from [TMDB](https://www.themoviedb.org), streaming
availability from JustWatch. This product uses the TMDB API but is not endorsed
or certified by TMDB.
