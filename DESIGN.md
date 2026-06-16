---
name: Swipe&Chill
description: Find a film or series everyone agrees on — fast, cinematic, and social.
colors:
  neon-flush: "#ff3d71"
  sunset-burn: "#ff8a5b"
  match-green: "#2ee6a6"
  skip-red: "#ff4d6d"
  hide-indigo: "#8b8bff"
  void: "#07070b"
  void-soft: "#0e0e15"
  surface: "#14141f"
  surface-raised: "#1c1c2b"
  border: "#26263a"
  ink: "#f4f4fb"
  muted: "#9a9ab5"
  faint: "#6a6a85"
typography:
  display:
    fontFamily: "Bricolage Grotesque Variable, Bricolage Grotesque, Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(3rem, 8vw, 3.75rem)"
    fontWeight: 800
    lineHeight: 1.02
    letterSpacing: "-0.03em"
  headline:
    fontFamily: "Bricolage Grotesque Variable, Bricolage Grotesque, Inter, ui-sans-serif, system-ui, sans-serif"
    fontSize: "1.5rem"
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: "-0.01em"
  title:
    fontFamily: "Inter, ui-sans-serif, system-ui, -apple-system, sans-serif"
    fontSize: "1.125rem"
    fontWeight: 600
    lineHeight: 1.3
  body:
    fontFamily: "Inter, ui-sans-serif, system-ui, -apple-system, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Inter, ui-sans-serif, system-ui, -apple-system, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 600
    letterSpacing: "0.06em"
rounded:
  pill: "9999px"
  card: "1.5rem"
  tile: "1rem"
  badge: "0.25rem"
spacing:
  xs: "0.5rem"
  sm: "0.75rem"
  md: "1rem"
  lg: "1.5rem"
  xl: "2.25rem"
  nav: "3.5rem"
components:
  button-primary:
    backgroundColor: "{colors.neon-flush}"
    textColor: "#ffffff"
    rounded: "{rounded.pill}"
    padding: "0 1.5rem"
    height: "2.75rem"
  button-primary-hover:
    backgroundColor: "{colors.neon-flush}"
    textColor: "#ffffff"
  button-surface:
    backgroundColor: "rgba(255,255,255,0.03)"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    padding: "0 1.5rem"
    height: "2.75rem"
  button-ghost:
    backgroundColor: "transparent"
    textColor: "{colors.muted}"
    rounded: "{rounded.pill}"
    padding: "0 1rem"
    height: "2.75rem"
  chip-selected:
    backgroundColor: "{colors.neon-flush}"
    textColor: "#ffffff"
    rounded: "{rounded.pill}"
    padding: "0.5rem 1rem"
  chip-default:
    backgroundColor: "rgba(255,255,255,0.03)"
    textColor: "{colors.muted}"
    rounded: "{rounded.pill}"
    padding: "0.5rem 1rem"
  toggle-card-selected:
    backgroundColor: "rgba(255,61,113,0.10)"
    textColor: "{colors.ink}"
    rounded: "{rounded.tile}"
    padding: "{spacing.md}"
  toggle-card-default:
    backgroundColor: "rgba(255,255,255,0.02)"
    textColor: "{colors.ink}"
    rounded: "{rounded.tile}"
    padding: "{spacing.md}"
---

# Design System: Swipe&Chill

## 1. Overview

**Creative North Star: "The Social Lobby"**

Swipe&Chill is the hallway between arriving at someone's place and actually pressing play. It has the feel of a casual, convivial space — low-stakes, warm, a little alive with anticipation — not the archive-like solemnity of a cinematheque or the cold chrome of a streaming dashboard. The interface never asks for attention; it holds space for the conversation happening around it. Posters do the heavy lifting. The UI is the floor beneath them.

The system is built on a near-black void that makes poster art pop as if edge-lit. Two warm accent colors — Neon Flush (coral-pink) and Sunset Burn (orange-amber) — trace where energy lives: primary actions, genre tags, the brand name. Three semantic decision colors carve clear territory for swipe outcomes: Emerald Match, Signal Skip, and Indigo Hide. The rest is dark tonal layering, a spectrum of four near-black surfaces separated by 6–8% lightness steps, not shadows.

Motion is physical and purposeful: the drag-and-fling of swiping, the spring-back snap, the glow that pulses under a primary CTA. Nothing animates that doesn't respond to a user action or convey state. The tone is "fast and easy" — not "premium and slow."

**What this system explicitly rejects:** corporate SaaS dashboards with sidebars and charts; Netflix-style endless carousel rows; the generic AI-template look (cream backgrounds, tracked uppercase eyebrows, identical card grids, gradient text); cold minimalism that strips the fun out of a film night.

**Key Characteristics:**
- Poster-first: the card is always the hero; chrome stays thin
- Pill-shaped controls throughout — everything round, nothing sharp
- Tonal dark layering instead of shadow; glow accents on brand elements only
- Semantic color discipline: Flush = primary action, Burn = genre/metadata, Match/Skip/Hide = outcomes
- Physical, tactile motion — swipes, springs, scale presses

## 2. Colors: The Film Night Palette

A near-black void anchors the system; two lit-from-within warm accents cut through for action and metadata; three unambiguous decision colors carry the swipe outcome vocabulary.

### Primary
- **Neon Flush** (`#ff3d71`): The brand accent. Used for the primary CTA, selected chip state, the `&` ligature in the logo, brand glows, focus rings, and the checkmark on selected toggle cards. Never used decoratively. Rare on-screen — its rarity is the point.
- **Sunset Burn** (`#ff8a5b`): Genre tags, companion metadata on film cards. Warmer and lower-energy than Flush — always supporting, never competing.

### Secondary
- **Emerald Match** (`#2ee6a6`): Swipe-right / match outcome only. Also the MatchScore percentage on cards. Never used outside this context.
- **Signal Skip** (`#ff4d6d`): Swipe-left / skip outcome only. A slightly cooled sibling to Flush — close enough to feel in-family, distinct enough to read unambiguously.
- **Indigo Hide** (`#8b8bff`): Swipe-up / hide outcome only. The cooler, calmer alternative to the two warm decision colors.

### Neutral
- **Void** (`#07070b`): True background — the outermost layer, the space between things.
- **Void Soft** (`#0e0e15`): A gentle step up from Void. Used for body background with glow overlays.
- **Surface** (`#14141f`): Cards, panels, preference sheets. The primary contained surface.
- **Surface Raised** (`#1c1c2b`): Elevated surfaces — poster card backgrounds before the image loads, inner containers.
- **Border** (`#26263a`): Dividers, input strokes, unselected chip borders. Visible but never prominent.
- **Ink** (`#f4f4fb`): Primary text — cool-tinted near-white, not pure white. Carries a faint blue-violet tint that harmonizes with the violet bias in the dark surfaces.
- **Muted** (`#9a9ab5`): Secondary text — supporting labels, taglines, body copy on cards. Verify ≥4.5:1 on dark surfaces; at this value on `--color-surface` the contrast is approximately 5.8:1 (passes).
- **Faint** (`#6a6a85`): Tertiary text — hints, instructional labels, footer-grade copy. Passes AA on Void at ~4.6:1. Use for non-essential text only.

### Named Rules
**The One Flush Rule.** Neon Flush appears on ≤10% of any given screen. It marks the one thing the user should do next: the primary button, the selected chip, the match indicator. When everything glows, nothing does.

**The Outcome Vocabulary Rule.** Match green, Skip red, and Indigo hide are reserved for swipe-outcome contexts only. Never repurpose these colors for generic states (error = skip-red is acceptable; warning is not skip-red). The system's fairness promise depends on these colors meaning exactly one thing.

## 3. Typography

**Display Font:** Bricolage Grotesque (variable) — the wordmark and page-level headlines.
**Body / UI Font:** Inter (variable, with `ui-sans-serif, system-ui, -apple-system, sans-serif` fallback) — everything else.

**Character:** Two families on a deliberate contrast axis. Bricolage Grotesque is a warm, slightly irregular display grotesk: it gives the brand moments — the "Swipe&Chill" wordmark, "It's a Match!", the celebratory headers — the lit-from-within presence the Social Lobby calls for, without drifting into editorial serif (which this gesture-driven tool rejects). Inter carries the working surface: film titles, body, metadata, labels — chosen for legibility at small sizes and strong 400→800 weight contrast. Both fonts are self-hosted (`@fontsource-variable/*`); nothing loads from an external CDN at runtime.

### Hierarchy
- **Display** (Bricolage Grotesque, 800 weight, clamp 3–3.75rem, line-height 1.02, tracking −0.03em): The wordmark "Swipe&Chill" and the celebratory result headers ("It's a Match!", "It's a close Match!"). The brand's voice, used sparingly.
- **Headline** (Bricolage Grotesque, 700–900 weight, 1.5rem+, line-height 1.2, tracking −0.01em): Page-level section headers — preference wizard titles, player-count, providers, settings, room join. Film titles on cards stay in Inter (the poster is the hero; chrome stays thin).
- **Title** (600 weight, 1.125rem, line-height 1.3): Toggle card labels, preference section headings, named options.
- **Body** (400 weight, 0.875rem, line-height 1.5): Card overviews, preference descriptions, instructional copy. Max 65ch for prose; compact UI can run denser.
- **Label** (600 weight, 0.75rem, letter-spacing 0.06em, uppercase): Media type badges, intent stamps (MATCH / SKIP / HIDE), status indicators, nav locale switcher. Uppercase + wide tracking separates labels from body without a size step.

### Named Rules
**The Two-Family Pairing Rule.** Exactly two typefaces, each with a fixed job. **Bricolage Grotesque** (display) is reserved for brand moments: the wordmark and page-level headlines (the `font-display` utility). **Inter** carries everything else — film/media titles, body, metadata, labels, inputs, the room code. Never use the display face for body, labels, or in-card film titles; never introduce a third typeface. The discipline keeps the display face a deliberate accent rather than decoration.

**The Weight Contrast Rule.** Weight is the primary hierarchy signal: 800 for brand, 700 for titles, 600 for interactive labels, 400 for reading. Never fill intermediate weights (500) for decorative reasons; use them only when a genuine third-level signal is needed.

## 4. Elevation

This system is flat-by-default. Depth is expressed through four sequential dark surface steps (Void → Void Soft → Surface → Surface Raised), not through drop shadows. The further from the viewport edge, the lighter the surface — not by much, but enough to read.

One exception: **accent glows.** Primary buttons cast a diffuse brand-colored shadow beneath them (`0 8px 30px -8px var(--color-brand)`) and selected chips cast a softer glow (`0 6px 20px -8px var(--color-brand)`). These aren't structural shadows; they're physical feedback — the button looks like it's lit from within.

The **glass utility** (`backdrop-filter: blur(16px) saturate(150%)`) is used exactly once per screen: the top navigation bar. It provides legible layering over the animated poster background without a hard surface. Never use glass as a decorative card treatment.

### Shadow Vocabulary
- **Brand Glow** (`0 8px 30px -8px #ff3d71`): Primary button active state. Signals the most important action on screen.
- **Chip Glow** (`0 6px 20px -8px #ff3d71`): Selected chip confirmation. Subtler; signals state, not call-to-action.

### Named Rules
**The Flat-By-Default Rule.** No drop shadows on cards, containers, or panels. Tonal surface layering is the only structural depth signal. Shadows appear only on brand-colored interactive elements as feedback glow.

**The One Glass Rule.** The glass backdrop-filter is reserved for the top navigation bar. It exists because the nav floats over the living poster background and must remain legible in all states. Using glass decoratively elsewhere — on cards, modals, preference sheets — collapses the hierarchy that makes the nav readable.

## 5. Components

### Buttons
Rounded-full on every variant — pill shape is non-negotiable. The system has no rectangular buttons.

- **Shape:** Full pill (`border-radius: 9999px`)
- **Primary** (brand background): `background: #ff3d71; color: white; padding: 0 1.5rem; height: 2.75rem (md) / 3.5rem (lg); font-weight: 600; box-shadow: 0 8px 30px -8px #ff3d71`. Scales to sm (h-9 / px-4) and lg (h-14 / px-8).
- **Hover / Focus:** `filter: brightness(1.1)` on primary; `:focus-visible` ring `2px solid #ff3d71` with 2px offset. Active state: `transform: scale(0.97)`, 200ms.
- **Surface variant:** Glass treatment (`background: rgba(255,255,255,0.03); backdrop-filter: blur(16px) saturate(150%); border: 1px solid rgba(38,38,58,0.8)`). Hover: border shifts to `rgba(255,255,255,0.2)`.
- **Ghost variant:** No background, no border. `color: #9a9ab5`. Hover: `color: #f4f4fb; background: rgba(255,255,255,0.05)`. Used for secondary in-form actions (join button).
- **Disabled:** `opacity: 0.4; pointer-events: none` across all variants.

### Chips
Filter pills for preference selection (genres, providers, vibes).

- **Unselected:** `background: rgba(255,255,255,0.03); border: 1px solid #26263a; color: #9a9ab5; border-radius: 9999px; padding: 0.5rem 1rem; font-size: 0.875rem; font-weight: 500`. Hover: border to `rgba(255,255,255,0.25)`, color to `#f4f4fb`.
- **Selected:** `background: #ff3d71; border-color: transparent; color: white; box-shadow: 0 6px 20px -8px #ff3d71`.
- **Active:** `transform: scale(0.95)`, 200ms ease-out.

### Toggle Cards
Larger selection tiles for preference categories (mood, media type). Used in `PreferenceWizard`.

- **Corner Style:** 16px radius (`border-radius: 1rem`)
- **Unselected:** `background: rgba(255,255,255,0.02); border: 1px solid #26263a`. Hover: border to `rgba(255,255,255,0.25)`.
- **Selected:** `background: rgba(255,61,113,0.10); border: 1px solid #ff3d71`. A brand-colored checkmark badge (20×20, `background: #ff3d71`, rounded-full) appears at top-right.
- **Active:** `transform: scale(0.98)`, 200ms.
- **Internal layout:** flex-col, 1rem padding, icon (24px) → title (semibold) → subtitle (0.875rem, muted).

### Swipe Card (Signature Component)
The core interaction surface. A full-bleed poster image with a gradient overlay, draggable via pointer events.

- **Container:** Absolute-positioned, fills its deck slot; `border-radius: 1.5rem`; `cursor: grab` (grabbing while dragging).
- **Poster:** `object-fit: cover`, full bleed. Fallback: dark `#1c1c2b` surface with 🎬 emoji.
- **Gradient overlay:** `background: linear-gradient(to top, black 0%, rgba(0,0,0,0.45) 45%, transparent 100%)`. Never flat — the gradient is always present for text legibility.
- **MatchScore badge:** Top-right, `background: rgba(0,0,0,0.6); backdrop-filter: blur(4px); border-radius: 9999px; padding: 0.375rem 0.75rem`. Score in `#2ee6a6` (match green), "Match" in ink.
- **Metadata strip:** Bottom, `padding: 1.25rem`. Media type badge → year → rating (muted, 0.75rem). Title in 1.5rem / extrabold / ink. Genres in Sunset Burn (`#ff8a5b`). Overview line-clamped to 2 lines in muted.
- **Intent label:** Centered overlay, appears at drag threshold. `border: 2px solid [outcome color]; color: [outcome color]; background: rgba(0,0,0,0.35); backdrop-filter: blur(4px); border-radius: 1rem; font-size: 1.875rem; font-weight: 900; text-transform: uppercase; letter-spacing: 0.05em`. Color maps: right = Match green, left = Skip red, up = Indigo hide.
- **Motion:** Snap-back: `transform 0.4s cubic-bezier(0.22, 1, 0.36, 1)`. Fling exit: `transform 0.26s ease-in`. Rotation: `x / 18` degrees during drag. No motion on drag (frame-synced pointer position).

### Inputs / Fields
Used for room join code entry.

- **Style:** `border-radius: 9999px; border: 1px solid #26263a; background: rgba(0,0,0,0.30); padding: 0.625rem 1rem; text-align: center; font-family: monospace; text-transform: uppercase; letter-spacing: 0.2em; outline: none`.
- **Focus:** Border shifts to `#ff3d71`. No box-shadow or glow; border shift is the sole focus signal (reinforced by `:focus-visible` ring from the global rule).
- **Placeholder:** Default tracking resets (`letter-spacing: normal`) so placeholder reads at body cadence.

### Navigation (TopBar)
- **Style:** Glass treatment (`backdrop-filter: blur(16px) saturate(150%); background: rgba(20,20,31,0.70); border-bottom: 1px solid #26263a`). Fixed height: `3.5rem`. `z-index: 40`.
- **Logo:** `Swipe` in Ink, `&` in Neon Flush (via `.text-gradient` class — note: only acceptable use of background-clip:text in this system, on a single character in the brand wordmark). `Chill` in Ink. `font-extrabold; tracking-tight; font-size: 1.125rem`.
- **Controls:** Locale switcher and sign-in as pill-shaped ghost controls (h-9, rounded-full, border, bg-white/3). Sign-in button inverts to white background / dark text (Google sign-in convention).
- **Active state:** No active underline or indicator on nav links; destination pages own their visual state.

## 6. Do's and Don'ts

### Do:
- **Do** keep the swipe card as the fullscreen hero — poster art, gradient, and intent labels only. Nothing competes with the card while swiping.
- **Do** use Neon Flush (`#ff3d71`) for primary actions, selected states, and the brand wordmark only. Every other use dilutes the brand signal.
- **Do** use pill shapes (`border-radius: 9999px`) for all interactive controls — buttons, chips, inputs, avatar wells. Round is the shape of this system.
- **Do** keep the glass treatment to the TopBar only. One frosted surface per screen.
- **Do** pair swipe outcomes with both color and text label — never color alone. Match / Skip / Hide must work for color-blind users.
- **Do** animate at 150–400ms. Snap-back at 400ms (ease-out-soft), fling exit at 260ms (ease-in), state transitions at 200ms (ease-out). Nothing slower.
- **Do** add a `prefers-reduced-motion: reduce` path for every animation — crossfade or instant swap. The global reset in `app.css` is a floor, not a substitute for per-component reduced-motion design.
- **Do** test German copy in every layout. German strings are ~30% longer on average; headings must not overflow their containers at mobile widths.
- **Do** use `--color-muted` (`#9a9ab5`) only for text that can afford to recede. Verify ≥4.5:1 against its surface before using it for any required-reading text.

### Don't:
- **Don't** use a cream, sand, or warm-tinted near-white background. The void is `#07070b`. Any drift toward the warm-neutral band destroys the cinematic feel and looks like 2025 AI output.
- **Don't** use border-left as a colored stripe accent on cards or list items. This is a side-stripe ban. Use background tints or full borders.
- **Don't** use gradient text anywhere except the single `&` character in the brand wordmark. Gradient text is decorative and meaningless; the design system uses it in exactly one character.
- **Don't** use the glass utility on cards, modals, preference sheets, or any surface below the TopBar. Glassmorphism as a default surface treatment is an absolute ban.
- **Don't** introduce a third typeface, and don't use the display face (Bricolage Grotesque) for body, labels, metadata, or in-card film titles. Two families only: Bricolage for brand moments, Inter for everything else.
- **Don't** use Match green, Skip red, or Indigo hide outside their swipe-outcome contexts. Repurposing outcome colors breaks the product's fairness signal.
- **Don't** add loading spinners in the middle of content. Use skeleton states that reflect the shape of the loading content.
- **Don't** build cluttered carousel rows or grid-of-posters browsing surfaces. One card at a time is the product's core promise. Multiple simultaneous choices contradict the design principle.
- **Don't** gate the primary action behind an auth prompt. Guests play in full; sign-in is always optional and always secondary in the visual hierarchy.
- **Don't** use enterprise chrome: sidebars, data tables, multi-column admin layouts. This is a couch app.
- **Don't** animate layout properties (width, height, top, left). Animate `transform` and `opacity` only.
