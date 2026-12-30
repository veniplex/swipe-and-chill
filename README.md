<p align="center"><a href="https://swipeandchill.veniplex.dev"><img src="docs/images/social-preview.jpg" alt="Swipe&amp;Chill, find something everyone's into tonight" width="860"></a></p>

<p align="center">
  <a href="https://swipeandchill.veniplex.dev"><img src="https://img.shields.io/badge/open-swipeandchill.veniplex.dev-e0245a" alt="Open the web app"></a>
  <img src="https://img.shields.io/badge/status-beta-ff9a70" alt="Beta">
  <a href="https://github.com/veniplex/swipeandchill/actions/workflows/check.yml"><img src="https://img.shields.io/github/actions/workflow/status/veniplex/swipeandchill/check.yml?branch=main&label=build" alt="Build"></a>
  <img src="https://img.shields.io/badge/runs%20on-web%20%7C%20iPhone%20%7C%20iPad-14141f" alt="Web, iPhone and iPad">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-AGPL--3.0-14141f" alt="License"></a>
</p>

"What do you want to watch?" "I don't mind, you choose." Forty minutes later the food is cold and nobody has pressed play.

This ends that. Everybody answers a few quick questions, then you swipe until there is a match. **[Open Swipe&Chill](https://swipeandchill.veniplex.dev)**, no account needed.

> [!IMPORTANT]
> **Swipe&Chill is a beta.** You can play it, but things may still change or break. Streaming services are the ones available in Germany for now, and the iOS app is not in the App Store yet.
>
> Something is odd? [Tell us](https://github.com/veniplex/swipeandchill/issues/new/choose), that is what a beta is for.

## How a movie night goes

1. **Say who is watching.** One to six people, and the streaming services you pay for.
2. **Say what you are in the mood for.** Funny, dark, cozy, brain off. Three short steps, and you can skip all of them.
3. **Swipe.** Right is *I'm in*, left is *Not tonight*, up is *Seen it*. Tap a card for the trailer and where to watch it.
4. **Press play.** It's a match, and nobody had to say "I don't mind".

Nobody agrees on anything? Then you get the three titles that came closest. That is still better than the menu of your streaming service.

<p align="center"><img src="docs/images/swipe.webp" alt="One film is swiped away, one is marked as seen, the third one is a match" width="250"></p>

## Things it does

<img src="docs/images/screens.webp" alt="Choosing a mood, swiping, a match, and a room with four people">

- **One device or everyone on their own.** Pass the phone around, or open a room, share the code and swipe at the same time.
- **Browser and iPhone in the same room.** Nobody has to install anything to join in.
- **Films and series you can really watch.** Pick your services, the rest stays out of the deck.
- **Secret answers.** On a shared phone nobody sees who wanted the romance.
- **A match score for the whole group.** Genres, mood, rating, length and age of a film count, for everybody. Blame the math, not each other.
- **Dealbreakers.** No horror means no horror.
- **No wrong swipes.** There is an undo button, and *Not tonight* is over after a day.
- **Random round.** No questions, just cards. For the truly exhausted.
- **A list of your matches**, for the next time somebody asks what that one film was called.

In English and German. The films in the pictures are made up. Sadly, also *Cat Burglar*.

## Things it doesn't do

- **Ads and payments.** There are none, and there will be none.
- **Make you sign up.** An account with Google or GitHub only keeps your matches, services and seen titles the same on all your devices.
- **Play the film.** It tells you where it runs. The remote is still under the sofa.

## Get it

| | How |
| --- | --- |
| **Browser** | [swipeandchill.veniplex.dev](https://swipeandchill.veniplex.dev), on any phone, tablet or computer. Add it to your home screen and it opens like an app. |
| **iPhone and iPad** | A native app for iOS 26 or newer. Until it is in the App Store, you [build it yourself](CONTRIBUTING.md#start-the-ios-app) with Xcode. |

## Good to know

<details>
<summary><b>When is it a match?</b></summary>

On one device you swipe together, so the first *I'm in* wins. In a room everybody swipes alone, and it is a match when everyone who is online likes the same title.

New titles keep coming until there is a match. The host of a room can also set a time limit: when it is over, the title with the most likes wins.
</details>

<details>
<summary><b>Where is my stuff?</b></summary>

Without an account, matches and seen titles stay in your browser or app. With one, they are in a database (Firebase), and no other account can read them. You can delete the account with everything in it in the settings.

The website counts visits and loading times with Vercel Analytics.
</details>

<details>
<summary><b>Run it yourself</b></summary>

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
</details>

<details>
<summary><b>What is in this repository?</b></summary>

| Folder | What |
| --- | --- |
| [`web/`](web) | Web app, and the API both apps use. SvelteKit and TypeScript |
| [`ios/`](ios) | iPhone and iPad app. SwiftUI |
| [`firebase/`](firebase) | Database rules and local emulators |

How it all fits together is in [docs/technical.md](docs/technical.md).
</details>

## Help, ideas, bugs

Something is broken, or you want something new? [Open an issue](https://github.com/veniplex/swipeandchill/issues/new/choose). A text sounds odd? [Tell us that too](https://github.com/veniplex/swipeandchill/issues/new?template=translation.yml).

Want to help? [CONTRIBUTING.md](CONTRIBUTING.md) takes you by the hand. Found a security hole? Please [tell us quietly](SECURITY.md). Built with the help of AI, the rules for agents are in [AGENTS.md](AGENTS.md).

## License

Free and open source under the [AGPL-3.0](LICENSE). Use it, change it, share it. If you pass on a changed version or run one as a website, its code has to be open under the same license, and it [names Swipe&Chill as its origin](NOTICE.md). Pictures, texts and ratings of films and series belong to others and are not part of this.

<sub>Private, non-commercial hobby project. Titles and images come from [TMDB](https://www.themoviedb.org), streaming availability from JustWatch. This product uses the TMDB API but is not endorsed or certified by TMDB. All titles and logos belong to their owners.</sub>
