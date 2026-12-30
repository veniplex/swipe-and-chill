<p align="center"><a href="https://swipeandchill.veniplex.dev"><img src="web/static/icons/icon-192.png" alt="Swipe&amp;Chill" width="120"></a></p>

<h1 align="center">Swipe&amp;Chill</h1>

"What do you want to watch?" "I don't mind, you choose." Forty minutes later the food is cold and nobody has pressed play.

This ends that. Everybody answers a few quick questions, then you swipe until there is a match. **[Open Swipe&Chill](https://swipeandchill.veniplex.dev)**, no account needed.

- **On one device or in a room.** Pass the phone around, or share a code and everybody swipes on their own. Up to six people.
- **Browser and iPhone in the same room.** Nobody has to install anything to join in.
- **Only what you can watch.** Pick your streaming services, the rest stays out of the deck.
- **A score that explains itself.** You see why a title came up. Blame the math, not each other.
- **No wrong swipes.** Skipped titles stay away for a day, not forever. Unless you want them to.
- **An account if you like.** It keeps your matches and services the same on all your devices.

In English and German.

## The iOS app

A native app for iPhone and iPad with iOS 26 or newer. It is not in the App Store yet, so for now you [build it yourself](CONTRIBUTING.md#start-the-ios-app) with Xcode.

## Something is wrong?

[Open an issue](https://github.com/veniplex/swipeandchill/issues/new/choose), also for ideas. Security holes please [quietly](SECURITY.md).

## Run it yourself

With [Node 24](https://nodejs.org) and Java 25 for the local database, no keys needed:

```bash
git clone https://github.com/veniplex/swipeandchill.git
cd swipeandchill/web
npm install
cp .env.example .env
npm run dev:firebase    # sign-in and database
npm run dev             # in a second terminal: http://localhost:5173
```

Films need a free [TMDB](https://www.themoviedb.org/settings/api) token, or the [sample titles](CONTRIBUTING.md#start-the-web-app).

| Folder | What |
| --- | --- |
| [`web/`](web) | Web app, and the API both apps use |
| [`ios/`](ios) | iPhone and iPad app |
| [`firebase/`](firebase) | Database rules and local emulators |

Want to change something? See [CONTRIBUTING.md](CONTRIBUTING.md) and [how it works](docs/technical.md). Built with the help of AI, the rules for agents are in [AGENTS.md](AGENTS.md).

## License

Free and open source under the [AGPL-3.0](LICENSE). Use it, change it, share it. If you pass on a changed version or run one as a website, its code has to be open under the same license, and it [names Swipe&Chill as its origin](NOTICE.md). Pictures, texts and ratings of films and series belong to others and are not part of this.

<sub>Private, non-commercial hobby project. Titles and images come from [TMDB](https://www.themoviedb.org), streaming availability from JustWatch. This product uses the TMDB API but is not endorsed or certified by TMDB. All titles and logos belong to their owners.</sub>
