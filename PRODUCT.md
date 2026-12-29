# Product

## Register

product

## Users

People deciding what to watch tonight — usually a couple or a small group (up to
6) on a couch, sometimes a solo viewer cutting through choice paralysis. They're
relaxed, often on a phone, and they want a decision in minutes, not a research
session. Two contexts:

- **Local play**: everyone in the same room; one phone is passed or one person
  swipes for the group after each player sets quick preferences.
- **Rooms**: friends join by 6-character code or invite link and swipe the same
  deck in real time, in the browser or in the iOS app.

The job to be done: *"Get us to one film or series everyone is happy with, fast,
without an argument."*

## Product Purpose

Swipe&Chill turns "what should we watch?" into a quick, playful swipe game.
Players answer up to three short steps of questions, every one of them optional,
then swipe Tinder-style through a ranked deck until there's a match. A transparent MatchScore (0–100) from a pure,
unit-tested engine explains why each title surfaced, so the result feels fair
rather than arbitrary. Success looks like: a group reaches a confident match in
under a few minutes and actually presses play, with no one feeling steamrolled.

It comes as a web app and as a native iPhone and iPad app. Both share one account
and the same rooms, so nobody has to install anything to join in.

Netflix × Tinder × Letterboxd — cleaner, faster, more playful. Speed and
fairness are the product; the UI exists to get out of the way and make the
decision feel fun.

## Brand Personality

Playful, fast, and social. The tone is warm and lighthearted — a game you play
with people you like, not a tool you operate. Swiping should feel tactile and a
little cheeky; matches should feel like a small celebration. Cinematic dark
styling sets the mood (poster-forward, filmic), but personality comes from
motion, momentum, and warmth, never from ceremony. Confident and decisive:
the app always has an opinion about what to show next.

Three words: **playful, fast, social**.

Emotional goals: delight on a match, momentum while swiping, ease and low stakes
throughout (a "wrong" swipe is never costly — skip hides 24h, hide is
permanent, neither is a dead end).

## Anti-references

- **Corporate SaaS dashboards** — no data-grid density, enterprise chrome,
  sidebars-and-charts, or settings-heavy first impressions.
- **Cluttered Netflix-style rows** — no endless infinite-scroll carousels or
  choice overload. The whole point is decisiveness; one card at a time.
- **Cold / clinical minimalism** — sterile grayscale that strips out the fun and
  warmth. The dark theme must feel cinematic and inviting, not austere.
- **Generic AI-template look** — no cream/sand backgrounds, tracked uppercase
  eyebrows over every section, identical icon-heading-text card grids, or
  gradient text used as decoration.

## Design Principles

- **Decision in minutes, not research.** Every screen should move the group
  closer to a single confident choice. Cut anything that invites browsing.
- **One card at a time.** Focus beats breadth. The deck shows the single best
  next option, not a wall of options to compare.
- **Fairness you can see.** The MatchScore and group logic are transparent, so
  the outcome feels earned, not random. Show the why.
- **Low-stakes play.** No swipe is punishing or irreversible in a way that
  stresses the user. Mistakes are cheap and recoverable.
- **Warmth through motion, not ornament.** Personality lives in tactile swipes,
  spring feedback, and match celebrations — not in decorative chrome.
- **Guests first.** The full game works with no account; sign-in only adds
  persistence. Never gate the fun behind auth.

## Accessibility & Inclusion

- Target **WCAG 2.1 AA**: body text ≥4.5:1 against the dark surfaces, large/bold
  text ≥3:1. Watch muted grays (`--color-muted`) on dark
  surfaces — verify they clear AA for any text role they carry.
- **Reduced motion is first-class.** Swiping, card transitions, and match
  celebrations all need a `prefers-reduced-motion: reduce` path (crossfade or
  instant). The global token reset exists; per-component motion must honor it.
- **Keyboard & focus.** Swipe actions (I'm in / not tonight / seen it) must be operable
  without a drag gesture; visible `:focus-visible` rings are already in place and
  must stay on all interactive controls.
- **Color independence.** Swipe outcomes (like green, skip red, seen indigo)
  must never rely on color alone — pair with icon, label, or motion so
  color-blind users get the same signal.
- **iOS follows the system**: VoiceOver actions for every swipe, Dynamic Type,
  light and dark appearance, Reduce Motion.
- **Internationalized.** DE / EN supported; copy and layouts must tolerate longer
  German strings without overflow.
