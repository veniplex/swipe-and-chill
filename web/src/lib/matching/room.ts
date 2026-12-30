/**
 * Decides when a room round is over. Pure, so web and iOS share one tested
 * implementation through the room API.
 */
import { titleKey, type Decision, type ResultCard } from '#lib/types.ts';

export interface RoomSwipe {
  player: string;
  title: string; // titleKey
  decision: Decision;
}

export interface RoundResult {
  kind: 'final' | 'close';
  items: ResultCard[];
  timeUp?: boolean;
}

export interface RoundProgress {
  /** There are no more titles to deal. */
  isComplete: boolean;
  /** The host's time limit has passed. */
  isTimeUp: boolean;
}

/**
 * @param players tokens of everyone who still counts, i.e. who is online
 * @returns the result, or null while the round is still open
 */
export function evaluateRound(cards: ResultCard[], players: string[], swipes: RoomSwipe[], { isComplete, isTimeUp }: RoundProgress): RoundResult | null {
  if (cards.length === 0 || players.length === 0) return null;
  const active = new Set(players);

  const likes = new Map<string, Set<string>>();
  const swiped = new Map<string, Set<string>>();
  for (const { player, title, decision } of swipes) {
    if (!active.has(player)) continue;
    swiped.set(player, (swiped.get(player) ?? new Set()).add(title));
    if (decision === 'like') likes.set(title, (likes.get(title) ?? new Set()).add(player));
  }

  const votes = (card: ResultCard) => likes.get(titleKey(card))?.size ?? 0;

  // Most liked first, then the best score.
  const ranked = [...cards].sort((a, b) => votes(b) - votes(a) || b.matchScore - a.matchScore);
  const best = ranked[0];
  if (votes(best) === active.size) return { kind: 'final', items: [best] };
  if (isTimeUp && votes(best) > 0) return { kind: 'final', items: [best], timeUp: true };

  const everyoneDone = isComplete && players.every((player) => (swiped.get(player)?.size ?? 0) >= cards.length);
  if (!everyoneDone && !isTimeUp) return null;
  return { kind: 'close', items: ranked.slice(0, 3) };
}
