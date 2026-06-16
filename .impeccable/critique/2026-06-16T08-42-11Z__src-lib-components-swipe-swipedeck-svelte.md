---
target: src/lib/components/swipe/SwipeDeck.svelte
total_score: 27
p0_count: 0
p1_count: 1
timestamp: 2026-06-16T08-42-11Z
slug: src-lib-components-swipe-swipedeck-svelte
---
## Design Health Score

| # | Heuristic | Score | Key Issue |
|---|-----------|-------|-----------|
| 1 | Visibility of System Status | 3 | Intent labels and drag feedback work; no deck position indicator ("3 of 20") |
| 2 | Match System / Real World | 4 | Tinder metaphor nailed — swipe right = like, left = skip, up = hide. Natural. |
| 3 | User Control and Freedom | 2 | No undo on a swipe. Empty state has no escape. |
| 4 | Consistency and Standards | 3 | Button set consistent; hide icon (open eye) semantically wrong |
| 5 | Error Prevention | 3 | Drag threshold prevents accidental flings; tap-vs-drag correctly disambiguated |
| 6 | Recognition Rather Than Recall | 3 | Button labels help; keyboard shortcuts wholly undiscoverable |
| 7 | Flexibility and Efficiency | 2 | Keyboard shortcuts exist but invisible; no undo |
| 8 | Aesthetic and Minimalist Design | 4 | Single card, three actions — exceptional focus |
| 9 | Error Recovery | 1 | Empty state gives no recovery path or guidance |
| 10 | Help and Documentation | 2 | Only "ⓘ Tap for details" hint; hide semantics opaque |
| **Total** | | **27/40** | **Acceptable** |

## Anti-Patterns Verdict

**LLM assessment**: Not AI-looking. Card-with-gradient is the intentional product metaphor. No slop tells. Component earns its simplicity.

**Deterministic scan**: Clean — zero findings across SwipeDeck, SwipeCard, CardContent.

## Overall Impression

Core is right. Single card, physics drag, intent labels — tight and purposeful. Weakness is at the edges: can't undo a swipe, hide icon lies about what it does, empty state abandons the user with no next move.

## What's Working

1. Drag physics: pointer capture, tap-vs-drag disambiguation (8px + 250ms), fling exit timing all well-engineered.
2. Focus + aesthetic minimalism: one card, next peeking at scale-[0.94] opacity-60 — exactly the right depth cue.
3. Color + label pairing on intent labels: satisfies the color-independence requirement.

## Priority Issues

**[P1] Intent label announces "HIDE" to screen readers at rest**
- Intent div always in DOM with opacity:0, text falls to $t('swipe.hide') when intent===null.
- Fix: aria-hidden={!intent} and aria-live="polite", or conditional render.

**[P2] Hide button icon is an open eye — semantically wrong**
- Open eye means "view/visible." Hide should use an eye-slash.
- Fix: Replace with eye-slash SVG.

**[P2] active:scale-90 is too aggressive on action buttons**
- DESIGN.md specifies scale(0.97–0.98). 90% reads as a bug.
- Fix: active:scale-[0.95] on all three buttons.

**[P2] Empty state provides no recovery path**
- Dashed box + empty text only. No "See matches," no "adjust prefs."
- Fix: Accept onfinish prop, add primary CTA + ghost "Adjust preferences."

**[P3] Keyboard shortcuts undiscoverable**
- ←/→/↑ work but nothing tells the user. 
- Fix: kbd legend row under buttons, hidden on touch (pointer:coarse).

## Persona Red Flags

**Casey (Mobile)**: Empty state with no next action; tight button spacing at 320px viewport.
**Sam (A11y)**: Intent label reads "HIDE" at rest; ⓘ hint at 11px is below 14px minimum.
**Jordan (First-timer)**: Upward swipe = hide is non-obvious; open-eye icon actively misleading.

## Minor Observations

- CardContent ⓘ hint: text-[11px] is below 14px mobile minimum. Use text-xs (12px).
- Next-card image div missing alt="" (should be empty string to signal decorative).
- --color-muted on gradient overlay is fine for dark-base posters but worth noting.

## Questions to Consider

- What does success look like at empty state — match or exhausted deck? Should states differ?
- Should Hide be permanent/global or per-session? If permanent, does it deserve more friction?
- Keyboard shortcuts cover ←/→/↑ but not Enter/Space for "expand detail." Intentional?
