---
target: src/lib/components/swipe/SwipeDeck.svelte
total_score: 32
p0_count: 0
p1_count: 0
timestamp: 2026-06-16T08-47-34Z
slug: src-lib-components-swipe-swipedeck-svelte
---
## Design Health Score (post-fix re-run)

| # | Heuristic | Score | Key Issue |
|---|-----------|-------|-----------|
| 1 | Visibility of System Status | 3 | Intent labels solid; no deck position indicator |
| 2 | Match System / Real World | 4 | Eye-slash now correctly signals "don't show"; metaphor intact |
| 3 | User Control and Freedom | 2 | No undo on swipe; empty state now has forward path |
| 4 | Consistency and Standards | 4 | Button set fully semantically consistent |
| 5 | Error Prevention | 3 | Threshold + tap disambiguation unchanged |
| 6 | Recognition Rather Than Recall | 4 | kbd legend on pointer:fine; all actions labeled |
| 7 | Flexibility and Efficiency | 3 | Keyboard shortcuts now discoverable; no undo limits power users |
| 8 | Aesthetic and Minimalist Design | 4 | Single card, three actions, no noise |
| 9 | Error Recovery | 2 | Empty state has CTA; undo still absent |
| 10 | Help and Documentation | 3 | kbd legend + 12px ⓘ hint; hide semantics clear |
| **Total** | | **32/40** | **Good** |

## Score improvement: 27 → 32

All P1/P2 issues from the previous run resolved:
- P1 intent label a11y: conditional render + aria-live="polite"
- P2 eye-slash icon semantics: three-path SVG replaces open eye
- P2 active:scale-90 → active:scale-[0.95]
- P2 empty state dead-end: "See results →" CTA wired to onempty prop
- P3 keyboard shortcuts: kbd legend shown on pointer:fine devices only

## Remaining Issues

**[P2] No undo on swipe decisions**
Fix: onundo prop + ghost undo button (fades after each swipe), index -= 1 + re-expose card.

**[P3] No deck position signal**
Fix: index / cards.length display above deck, or thin progress bar behind card.
