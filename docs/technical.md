# How it works

The web app and its API are built with SvelteKit 3, Svelte 5 and TypeScript and run on Vercel. The iOS app is SwiftUI. Accounts and rooms live in Firebase.

[`PRODUCT.md`](../PRODUCT.md) describes what the product is, [`DESIGN.md`](../DESIGN.md) how it looks.

## How it fits together

- **One account.** Both apps sign in to the same Firebase project with Google or
  GitHub. Matches, streaming services, seen and skipped titles live in Firestore
  under `users/{uid}`, readable only by their owner. What a guest collected moves
  into the account on the first sign-in. Playing never requires an account.
- **One API.** TMDB requests, matching and rooms run in `web/src/routes/api`. The
  iOS app calls the same endpoints, so a room can mix browsers and iPhones.
- **Rooms.** A room is one Firestore document that only the server can read or
  write. After every change the server touches `pings/{code}`; clients listen to
  that, then fetch the state, and poll as a fallback.
- **Decks.** Titles are dealt 20 at a time, and again before anyone runs out: in a
  room by the server, on one device by asking for a deck without the titles
  already dealt. A round ends with a match, at the host's time limit, when TMDB
  has nothing left, or after 200 titles in a room.
- **Matching.** `web/src/lib/matching` is a pure, unit-tested scoring engine.

## Run it locally

You need Node 22.17+, Java 25+ for the Firebase emulators, and Xcode 26+ for the
iOS app.

```bash
cd web
npm install
cp .env.example .env        # works as it is, add a TMDB token
npm run dev:firebase        # sign-in and database, http://127.0.0.1:4000
npm run dev                 # in a second terminal: http://localhost:5173
```

No TMDB token yet? Run `npm run dev:tmdb-stub` next to it and set
`TMDB_API_BASE` as described in `.env.example`. It serves a few sample titles.

Everything listens on this computer only. The emulators know no real Google or
GitHub accounts: choose or invent a test account when signing in. Their data is
gone when they stop.

For iOS, open `ios/SwipeAndChill.xcodeproj` and run the `SwipeAndChill` scheme in
a simulator. The Debug configuration talks to the local servers above. A real
iPhone cannot reach them; use the Release configuration with the live site there.

| Check | Command |
| --- | --- |
| Web types | `npm run check` in `web/` |
| Web tests | `npm test` in `web/` |
| iOS tests | ⌘U in Xcode |

## Go live

**Firebase** ([console](https://console.firebase.google.com))

1. Create a project and a Firestore database (production mode). Deploy the rules
   from `firebase/`:
   `npx firebase-tools@16 deploy --only firestore --project <project-id>`
2. Authentication → Sign-in method: enable Google and GitHub. GitHub needs an
   [OAuth app](https://github.com/settings/developers) with the callback URL
   `https://<site>/__/auth/handler`.
3. Google Cloud console → APIs & Services → Credentials → the *Web client* made
   by Firebase: add `https://<site>` as a JavaScript origin and
   `https://<site>/__/auth/handler` as a redirect URI.
4. Authentication → Settings → Authorized domains: add `<site>`.
5. Project settings → Your apps: add a web app, and an iOS app with the bundle ID
   `dev.veniplex.swipeandchill`.
6. Project settings → Service accounts: generate a private key for the server.

`<site>` is `swipeandchill.veniplex.dev`. Sign-in runs under that address on the
website and in the app; `web/src/hooks.server.ts` passes it on to Firebase.

**Vercel**

Set the project's Root Directory to `web` and add the variables from
[`web/.env.example`](../web/.env.example), without `PUBLIC_FIREBASE_EMULATOR`.
`PUBLIC_FIREBASE_AUTH_DOMAIN` is `<site>`, `FIREBASE_SERVICE_ACCOUNT` the content
of the key file. The key and the TMDB token stay on the server; only `PUBLIC_*`
values reach the browser.

**App Store**

1. Create `ios/Config/Release.local.xcconfig` (not in git) with
   `DEVELOPMENT_TEAM` and the Firebase values listed in `Release.xcconfig`. The
   Google button appears once `GOOGLE_REVERSED_CLIENT_ID` is set.
2. Archive in Xcode.
3. App Review guideline 4.8 asks apps with Google or GitHub sign-in for an
   equivalent such as Sign in with Apple. That is not built yet and needs a paid
   developer account.

Invite links open the website. To have them open the app directly, the site needs
an `apple-app-site-association` file with your team ID and the app the matching
Associated Domains entitlement.
