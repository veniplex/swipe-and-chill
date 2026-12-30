import { describe, expect, it } from 'vitest';
import type { Decision, ResultCard } from '#lib/types.ts';
import { evaluateRound, type RoomSwipe } from './room.ts';

const card = (id: number, matchScore: number, mediaType: 'movie' | 'tv' = 'movie'): ResultCard => ({
  id,
  mediaType,
  matchScore,
  title: `Title ${id}`,
  overview: '',
  posterUrl: null,
  backdropUrl: null,
  year: 2020,
  genres: [],
  rating: 7,
  tmdbUrl: ''
});
const cards = [card(1, 90), card(2, 80), card(3, 70), card(4, 60)];
const swipe = (player: string, id: number, decision: Decision, type = 'movie'): RoomSwipe => ({
  player,
  title: `${type}:${id}`,
  decision
});
const open = { isComplete: false, isTimeUp: false };
const all = (player: string, liked: number[]) =>
  cards.map((c) => swipe(player, c.id, liked.includes(c.id) ? 'like' : 'skip'));

describe('evaluateRound', () => {
  it('stays open until everyone likes the same title', () => {
    expect(evaluateRound(cards, ['a', 'b'], [swipe('a', 1, 'like')], open)).toBeNull();
    expect(evaluateRound(cards, ['a', 'b'], [swipe('a', 1, 'like'), swipe('b', 2, 'like')], open)).toBeNull();
  });

  it('ends with a match once all players like one title', () => {
    const result = evaluateRound(cards, ['a', 'b'], [swipe('a', 2, 'like'), swipe('b', 2, 'like')], open);
    expect(result).toEqual({ kind: 'final', items: [cards[1]] });
  });

  it('ignores players who left', () => {
    const swipes = [swipe('a', 3, 'like'), swipe('gone', 1, 'like')];
    expect(evaluateRound(cards, ['a'], swipes, open)?.items[0].id).toBe(3);
  });

  it('does not mix up a movie and a series with the same id', () => {
    const mixed = [card(7, 90, 'movie'), card(7, 80, 'tv')];
    expect(evaluateRound(mixed, ['a', 'b'], [swipe('a', 7, 'like'), swipe('b', 7, 'like', 'tv')], open)).toBeNull();
  });

  it('offers the three most liked titles when the deck runs out', () => {
    const result = evaluateRound(cards, ['a', 'b', 'c'], [...all('a', [4]), ...all('b', [4]), ...all('c', [2])], {
      ...open,
      isComplete: true
    });
    expect(result?.kind).toBe('close');
    expect(result?.items.map((c) => c.id)).toEqual([4, 2, 1]);
  });

  it('waits for more titles instead of giving up', () => {
    expect(evaluateRound(cards, ['a', 'b'], [...all('a', [4]), ...all('b', [2])], open)).toBeNull();
  });

  it('lets the most liked title win when the time is up, then the best score', () => {
    const over = { ...open, isTimeUp: true };
    const swipes = [swipe('a', 3, 'like'), swipe('b', 3, 'like'), swipe('c', 1, 'like')];
    expect(evaluateRound(cards, ['a', 'b', 'c'], swipes, over)).toEqual({ kind: 'final', items: [cards[2]], timeUp: true });
    const tie = [swipe('a', 3, 'like'), swipe('b', 2, 'like')];
    expect(evaluateRound(cards, ['a', 'b', 'c'], tie, over)?.items[0].id).toBe(2);
  });

  it('suggests the best titles when the time is up without a like', () => {
    const result = evaluateRound(cards, ['a', 'b'], [swipe('a', 1, 'skip')], { ...open, isTimeUp: true });
    expect(result?.kind).toBe('close');
    expect(result?.items).toHaveLength(3);
  });
});
