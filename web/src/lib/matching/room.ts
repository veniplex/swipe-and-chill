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
}

/**
 * @param players tokens of everyone who still counts, i.e. who is online
 * @returns the result, or null while the round is still open
 */
export function evaluateRound(cards: ResultCard[], players: string[], swipes: RoomSwipe[]): RoundResult | null {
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

  // `cards` is sorted by score, so the best shared like wins.
  const match = cards.find((card) => votes(card) === active.size);
  if (match) return { kind: 'final', items: [match] };

  const everyoneDone = players.every((player) => (swiped.get(player)?.size ?? 0) >= cards.length);
  if (!everyoneDone) return null;

  const ranked = [...cards].sort((a, b) => votes(b) - votes(a) || b.matchScore - a.matchScore);
  return { kind: 'close', items: ranked.slice(0, 3) };
}
