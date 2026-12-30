# Instructions for AI agents

Swipe&Chill helps a group find a film or series everyone agrees on: a SvelteKit web app with the API in `web/`, a SwiftUI app in `ios/`, Firebase rules in `firebase/`. Fast, small and easy to read matters more than the number of features.

Read before you change something:

- [CONTRIBUTING.md](CONTRIBUTING.md): the way from an issue to a pull request, and the rules for code
- [docs/technical.md](docs/technical.md): how the parts fit together, how to run and publish them
- [PRODUCT.md](PRODUCT.md) and [DESIGN.md](DESIGN.md): what the product is and how it looks

## Commands

In `web/`:

```bash
npm run dev:firebase   # sign-in and database
npm run dev            # http://localhost:5173
npm run check          # types, has to pass without errors and warnings
npm test
npm run build
```

## Code

- Change only what the issue needs. No refactoring on the side, no options nobody asked for.
- Look for something that already does it before you write it. Reuse the components in `web/src/lib/components` and `ios/SwipeAndChill/Components`.
- Prefer deleting to adding. No new dependency without asking.
- Both apps use the same API and mirror the ids in `web/src/lib/constants.ts`. Change them together.
- `web/src/lib/matching` stays pure and tested.

## Texts

- Every text of the apps is in English and German. README, docs, issues and commits are English.
- Say it once and briefly.

## Security

- Never write secrets, real names or addresses into code, tests, pictures or commits. Never read or print `.env`.
- Only `PUBLIC_*` values may reach the browser.
- `firebase/firestore.rules`: every account reaches only its own data, rooms only the server.

## Not commercial

The free TMDB API is for non-commercial use. No ads, no payments, no sponsor button and no `FUNDING.yml`. The TMDB notice in the apps and the README stays.

Never push to `main` or publish without being asked.
