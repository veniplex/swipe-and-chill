# Contributing

Nice that you are here! You don't have to be a programmer: a clear bug report or a better sentence helps as much as code.

## How we work

1. **First an issue.** [Open one](https://github.com/veniplex/swipeandchill/issues/new/choose) and fill in the form. Look first if there is one already. A typo needs none.
2. **Then a short OK**, so nobody builds something for nothing. If you want to do it yourself, say so there.
3. **Then a pull request** with `Fixes #12` and the number of the issue. One issue, one pull request.

Only the maintainer, [@veniplex](https://github.com/veniplex), can write to this repository. You work in your own copy, a **fork**, and ask for your change to be taken over.

## Help without code

- **Correct a text of the website.** Open [`web/src/lib/i18n/dictionaries.ts`](web/src/lib/i18n/dictionaries.ts), click the pen and change it. Leave everything in curly brackets as it is, the app puts something in there.
- **Correct a description or a picture of a film.** Those come from [TMDB](https://www.themoviedb.org). Correct them there and they arrive here by themselves.

## Start the web app

You need [Git](https://git-scm.com), [Node 24](https://nodejs.org) and Java 25 or newer for the Firebase emulators. Click **Fork** on the project page, then:

```bash
git clone https://github.com/YOUR-NAME/swipeandchill.git
cd swipeandchill/web
npm install
cp .env.example .env
npm run dev:firebase    # sign-in and database
npm run dev             # in a second terminal: http://localhost:5173
```

For films, put a free [TMDB token](https://www.themoviedb.org/settings/api) into `.env`. You don't have one? Run `npm run dev:tmdb-stub` in a third terminal and remove the `#` in front of `TMDB_API_BASE` in `.env`. That gives you a few sample titles.

## Start the iOS app

You need a Mac with Xcode 26 or newer. Start the web app first, then open `ios/SwipeAndChill.xcodeproj` and run the `SwipeAndChill` scheme in a simulator. It talks to the servers on your Mac. A real iPhone cannot reach those, [docs/technical.md](docs/technical.md#go-live) says what it needs.

## Your change

```bash
git switch -c fix-room-code
npm run check
npm test
npm run build
git add .
git commit -m "Rooms: accept codes in lower case"
git push -u origin fix-room-code
```

The npm commands run in `web/`. For the iOS app, run the tests in Xcode with ⌘U. Then open the pull request on GitHub. A red cross is no drama: click **Details**, the last lines say what is wrong.

## Rules for code

- **Keep it small and simple.** Change only what the issue needs, and write it like the code around it.
- **Code and comments are in English.** A comment says why, not what.
- **New texts** are in English and German: `web/src/lib/i18n/dictionaries.ts` for the web app, `Localizable.xcstrings` for the iOS app.
- **Both apps share one API.** A change in `web/src/routes/api` must not break the iOS app.
- **Anything you can see** follows [DESIGN.md](DESIGN.md).
- **No new dependency** without a good reason.
- **No secrets** and nothing private.

AI is welcome, [AGENTS.md](AGENTS.md) has the rules for agents. It is still your pull request: you have read every line and can explain it.

By contributing you agree that your work is published under the [license](LICENSE) of this project and the terms in [NOTICE.md](NOTICE.md).
