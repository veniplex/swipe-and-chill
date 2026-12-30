---
name: Swipe&Chill
description: Find a film or series everyone agrees on — fast, cinematic, and social.
colors:
  flush: "#ff3d71"
  flush-fill: "#e0245a"
  burn: "#ff9a70"
  like: "#2ee6a6"
  skip: "#ff5c79"
  seen: "#9d9dff"
  void: "#07070b"
  surface: "#14141f"
  raised: "#1e1e2d"
  line: "#34344f"
  ink: "#f4f4fb"
  muted: "#a6a6bf"
typography:
  display:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontWeight: 800
    letterSpacing: "-0.03em"
  headline:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "1.875rem"
    fontWeight: 800
    letterSpacing: "-0.02em"
  body:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
  label:
    fontFamily: "Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 600
rounded:
  pill: "9999px"
  card: "1.5rem"
  tile: "1rem"
components:
  button-primary:
    backgroundColor: "{colors.flush-fill}"
    textColor: "#ffffff"
    rounded: "{rounded.pill}"
    height: "3.25rem"
  button-surface:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    height: "3.25rem"
  button-ghost:
    backgroundColor: "transparent"
    textColor: "{colors.muted}"
    rounded: "{rounded.pill}"
    height: "2.75rem"
---

# Design System: Swipe&Chill

Sections 1 to 6 describe the brand and the web app. The iOS app shares the colors,
the words and the swipe card, and otherwise follows Apple's guidelines: section 7.
The tokens live in `web/src/app.css` and in the iOS asset catalog.

## 1. Overview

**Creative North Star: "The Social Lobby"**

Swipe&Chill is the hallway between arriving at someone's place and actually pressing play. It has the feel of a casual, convivial space — low-stakes, warm, a little alive with anticipation — not the archive-like solemnity of a cinematheque or the cold chrome of a streaming dashboard. The interface never asks for attention; it holds space for the conversation happening around it. Posters do the heavy lifting. The UI is the floor beneath them.

The system is built on a near-black void that makes poster art pop as if edge-lit. Two warm accent colors, Flush (coral-pink) and Burn (orange-amber), trace where energy lives: primary actions, genres, the brand name. Three decision colors belong to the swipe outcomes: Like, Skip and Seen. The rest is dark tonal layering of three near-black surfaces, not shadows.

Motion is physical and purposeful: the drag-and-fling of swiping, the spring-back snap, the glow that pulses under a primary CTA. Nothing animates that doesn't respond to a user action or convey state. The tone is "fast and easy" — not "premium and slow."

**What this system explicitly rejects:** corporate SaaS dashboards with sidebars and charts; Netflix-style endless carousel rows; the generic AI-template look (cream backgrounds, tracked uppercase eyebrows, identical card grids, gradient text); cold minimalism that strips the fun out of a film night.

**Key Characteristics:**
- Poster-first: the card is always the hero; chrome stays thin
- Pill-shaped controls throughout — everything round, nothing sharp
- Tonal dark layering instead of shadow, except on the swipe cards; glow accents on brand elements only
- Semantic color discipline: Flush = primary action, Burn = genre/metadata, Like/Skip/Seen = outcomes
- Physical, tactile motion — swipes, springs, scale presses

## 2. Colors: The Film Night Palette

A near-black void anchors the system; two lit-from-within warm accents cut through for action and metadata; three unambiguous decision colors carry the swipe outcome vocabulary.

### Primary
- **Flush** (`#ff3d71`): the brand accent. The `&` in the logo, focus rings, progress, glows. Never behind white text: that is only 3.4:1.
- **Flush Fill** (`#e0245a`): the same accent as a background for white text, 4.6:1. Primary buttons and selected choices.
- **Burn** (`#ff9a70`): genres and small companion facts. Supports, never competes.

### Outcomes
- **Like** (`#2ee6a6`): "I'm in", and the match score, which predicts exactly that.
- **Skip** (`#ff5c79`): "Not tonight". Also errors and destructive actions.
- **Seen** (`#9d9dff`): "Seen it".

### Neutral
- **Void** (`#07070b`): the page.
- **Surface** (`#14141f`): fields, tiles, secondary buttons.
- **Raised** (`#1e1e2d`): one step up. Image placeholders, the active navigation item.
- **Line** (`#34344f`): borders and dividers.
- **Ink** (`#f4f4fb`): text. Cool near-white, not pure white.
- **Muted** (`#a6a6bf`): supporting text. The dimmest text there is, so everything readable passes AA.

### Named Rules
**The One Flush Rule.** Flush appears on ≤10% of any given screen. It marks the one thing the user should do next: the primary button, the selected chip, the match indicator. When everything glows, nothing does.

**The Outcome Vocabulary Rule.** Like, Skip and Seen are reserved for swipe outcomes. The only exception is Skip for errors and deletion. The system's fairness promise depends on these colors meaning exactly one thing.

## 3. Typography

**Display / Body Font:** Inter (with `ui-sans-serif, system-ui, -apple-system, sans-serif` fallback)

**Character:** A single family carries everything — headings at extreme weight, labels at tight size, metadata at muted tone. Inter's legibility at small sizes and strong weight contrast between 400 and 800 makes one-family feel intentional rather than economical. No serif pairing; this is a gesture-driven tool, not an editorial surface.

### Hierarchy
- **Display** (800, large, tracking −0.03em): the wordmark on the home screen only.
- **Headline** (800, about 1.9rem): one per screen, usually a question.
- **Card title** (800, 1.65rem): the film on a card.
- **Body** (400, 1rem): everything to read. Max 65ch for prose.
- **Label** (500 to 600, 0.875rem): field labels, facts, navigation. Sentence case, no uppercase.

### Named Rules
**The One Family Rule.** Inter carries every size and weight across the system. Don't introduce a second typeface to add "warmth" or "personality" — the warmth is in the color palette and the motion, not the type. A second font would break the spare, focused voice.

**The Weight Contrast Rule.** Weight is the primary hierarchy signal: 800 for headlines, 600 for anything interactive, 500 for facts, 400 for reading.

## 4. Elevation

This system is flat-by-default. Depth is expressed through three dark surface steps (Void → Surface → Raised), not through drop shadows. The further from the viewport edge, the lighter the surface — not by much, but enough to read.

Two exceptions. Swipe cards are things to pick up, so they cast a shadow, a deeper one while held. And the primary button casts a soft Flush glow (`0 8px 30px -10px`). It marks the most important action, and there is one per screen.

The header is the only glass surface (`bg-void/70` with a blur). It floats over the poster wall and has to stay readable.

### Named Rules
**The Flat-By-Default Rule.** No drop shadows on containers or panels. Tonal surface layering is the only structural depth signal. Only the swipe cards and the primary button's glow are exempt.

**The One Glass Rule.** The glass backdrop-filter is reserved for the header. Not for cards, dialogs or buttons.

## 5. Components

### Buttons (`Button.svelte`)
Always a pill. Three variants: **primary** (Flush Fill, white text, glow), **surface** (Surface with a Line border) and **ghost** (text only, Muted). At least 44px high. Pressing scales to 0.97; disabled is 40% opacity.

### Choices (`Choice.svelte`, `Chip.svelte`, mood tiles)
Every choice is a native control or carries `aria-pressed`. Moods are tiles with a line icon in Burn and genres are chips; selected means a Flush Fill background with white text. Either-or questions are segmented radio groups, where the selected segment is Raised with Ink text.

### Swipe card (`TitleCard.svelte`, `SwipeDeck.svelte`)
- 2:3 poster with a gradient to black, so the text stays readable on any poster. No poster: a film icon on Raised.
- Top right the score, on solid black. Bottom: title, facts, genres in Burn, two lines of overview.
- Dragging shows the outcome's label in its color. Right: I'm in, left: not tonight, up: seen it.
- Four buttons below do the same, arrow keys too, and undo brings back the last card. The buttons always carry their label.
- A stack: the cards behind are smaller, lower and darker, and come forward as the top one leaves. A thin light edge and a soft shadow lift them off each other.
- The card follows the finger, lifts, tilts and turns `x / 20` degrees, the other way when held near its lower edge. The label and a tint of its color grow until letting go decides.
- It flies on in the direction and at the speed it was let go, 240–380ms, or springs back in 420ms. The next card can be taken at once, and undo brings a card back from where it left.

### Dialogs (`Dialog.svelte`)
A native `<dialog>`: a sheet from the bottom on phones, centered on larger screens.

### Logo (`web/static/logo.svg`)
A swipe card in Ink with Flush sunglasses, the next card behind it. It stands on Void or without a background, and always keeps its colors and its tilt. `node scripts/gen-icons.mjs` makes the icons of both apps from this one file.

### Icons
Lucide on the web, SF Symbols on iOS. No emoji.

## 6. Do's and Don'ts

### Do:
- **Do** keep the swipe card as the fullscreen hero — poster art, gradient, and intent labels only. Nothing competes with the card while swiping.
- **Do** use Flush for primary actions, selected states and the wordmark only.
- **Do** use pill shapes (`border-radius: 9999px`) for all interactive controls — buttons, chips, inputs, avatar wells. Round is the shape of this system.
- **Do** keep the glass treatment to the header.
- **Do** pair swipe outcomes with both color and text label — never color alone. The outcomes must work for color-blind users.
- **Do** animate at 150–400ms. Snap-back at 400ms (ease-out-soft), fling exit at 260ms (ease-in), state transitions at 200ms (ease-out). Nothing slower.
- **Do** add a `prefers-reduced-motion: reduce` path for every animation — crossfade or instant swap. The global reset in `app.css` is a floor, not a substitute for per-component reduced-motion design.
- **Do** test German copy in every layout. German strings are ~30% longer on average; headings must not overflow their containers at mobile widths.
- **Do** use `--color-muted` (`#a6a6bf`) only for text that can afford to recede. Nothing is dimmer than that.

### Don't:
- **Don't** use a cream, sand, or warm-tinted near-white background. The void is `#07070b`. Any drift toward the warm-neutral band destroys the cinematic feel and looks like 2025 AI output.
- **Don't** use border-left as a colored stripe accent on cards or list items. This is a side-stripe ban. Use background tints or full borders.
- **Don't** use gradient text. The `&` in the wordmark is plain Flush.
- **Don't** use glass on cards, dialogs or any other surface below the header.
- **Don't** introduce a second typeface. Inter at multiple weights is the entire typographic vocabulary.
- **Don't** add loading spinners in the middle of content. The shuffling cards are the loading state of a game.
- **Don't** build cluttered carousel rows or grid-of-posters browsing surfaces. One card at a time is the product's core promise. Multiple simultaneous choices contradict the design principle.
- **Don't** gate the primary action behind an auth prompt. Guests play in full; sign-in is always optional and always secondary in the visual hierarchy.
- **Don't** use enterprise chrome: sidebars, data tables, multi-column admin layouts. This is a couch app.
- **Don't** animate layout properties (width, height, top, left). Animate `transform` and `opacity` only.

## 7. iOS

The app should feel like it came with the phone. The brand shows in the posters, the accent color and the words, not in custom controls.

- **System first.** `TabView`, `NavigationStack`, `List`, `Form`, sheets and menus with their default look. The system font instead of Inter.
- **Liquid Glass belongs to the controls**, never to content: the tab bar, toolbars, `.glassProminent` for the one main action of a screen, `.glass` for the others. Cards and rows stay opaque.
- **Light and dark.** The app follows the system. Colors in the asset catalog have a darker variant for light mode, so accents stay readable on white. Swipe cards are dark in both.
- **Home.** Posters over the whole screen, veiled behind the logo, the name and two buttons in the center. "Play" asks in a sheet whether it is one device or a room.
- **First start.** Sign in or go on without an account, then services, name, appearance and language. Both steps can be skipped, and nobody sees them twice.
- **Choosing.** Options are things to tap, not form rows: tiles for moods, tilted once chosen, cards for a few choices, chips for many. Settings stay a plain form.
- **Details.** Picture, poster and title on top, then the facts, where to watch, story, cast and similar titles. The TMDB notice closes the page.
- **Waiting.** Content that loads shows its shape with `.skeleton()`, a button that works shows `BusyLabel`, a round being dealt shows the shuffled deck. No lone spinner in an empty screen.
- **Asking first.** Signing out and resetting the swipes ask once, deleting the account twice. Resetting sits with the hidden titles, deleting alone near the end of the settings, away from signing out. Only the about section comes after it.
- **Large text.** Reading screens grow without limit. The card, the deck's buttons and the result stop at a size that still fits; the detail sheet has everything in full size. Very large text replaces the poster wall with a plain background.
- **VoiceOver.** The top card is one element with an action for each outcome. The wall is hidden, room codes are spelled out.
- **Motion and touch.** Springs for the card, haptics when an outcome locks in and on a match. Reduce Motion stops the drifting wall and the flying cards.
- **iPad.** Same screens, content capped to a readable width, arrow keys and ⌘Z work in the deck.
- **Words.** English is the source language, German sits in `Localizable.xcstrings`. Same terms as on the web.
