# Security

## Report a problem

Please don't open a public issue. Use [**Report a vulnerability**](https://github.com/veniplex/swipeandchill/security/advisories/new), only the maintainer can read it. Tell us what happens and how to repeat it.

We fix it, publish the fix, and then say what it was, with your name if you like. There is no bounty, only gratitude.

Only the version on [swipeandchill.veniplex.dev](https://swipeandchill.veniplex.dev) and the newest code in `main` get fixes.

## How the apps protect you

- Playing needs no account.
- Sign-in runs through Firebase Authentication with Google or GitHub. The apps never see a password.
- The database rules ([firestore.rules](firebase/firestore.rules)) let every account read and change only its own data.
- Rooms can only be read and changed by the server.
- The TMDB token and the key of the database stay on the server.

Not a vulnerability: the public Firebase values (`PUBLIC_FIREBASE_*`), which only say which project is asking, or things that need an attacker who already controls your device.
