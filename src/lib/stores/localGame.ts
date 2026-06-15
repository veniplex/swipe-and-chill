/**
 * Local (single-device) game state, persisted to sessionStorage so the
 * /match and /result routes can share it across navigations without a backend.
 */
import { browser } from '$app/environment';
import { writable } from 'svelte/store';
import { RELEASE_DEFAULT_START, CURRENT_YEAR } from '$lib/config';
import type { Preferences, SessionFilters, ResultCard } from '$lib/types';

export function defaultPreferences(): Preferences {
  return {
    media: 'any',
    moods: [],
    genres: [],
    runtime: 'any',
    releaseFrom: RELEASE_DEFAULT_START,
    releaseTo: CURRENT_YEAR,
    contentLevel: 'any',
    watchLanguage: 'de',
    notability: 'any',
    rating: 'any',
    dealbreakers: [],
    chaos: false
  };
}

export interface LocalGameState {
  sessionId: string;
  playerCount: number;
  preferences: Preferences[];
  filters: SessionFilters;
  results: ResultCard[];
  finalMatch: ResultCard | null;
  closeMatches: ResultCard[];
  surprise: boolean;
  createdAt: number;
}

const key = (sessionId: string) => `sc:local:${sessionId}`;

export function newSessionId(): string {
  return (browser && crypto.randomUUID?.()) || Math.random().toString(36).slice(2, 10);
}

export function createLocalGame(filters: SessionFilters, playerCount = 2, surprise = false): LocalGameState {
  const sessionId = newSessionId();
  const state: LocalGameState = {
    sessionId,
    playerCount,
    preferences: Array.from({ length: playerCount }, () => defaultPreferences()),
    filters,
    results: [],
    finalMatch: null,
    closeMatches: [],
    surprise,
    createdAt: Date.now()
  };
  saveLocalGame(state);
  return state;
}

export function saveLocalGame(state: LocalGameState) {
  if (!browser) return;
  sessionStorage.setItem(key(state.sessionId), JSON.stringify(state));
}

export function loadLocalGame(sessionId: string): LocalGameState | null {
  if (!browser) return null;
  const raw = sessionStorage.getItem(key(sessionId));
  if (!raw) return null;
  try {
    return JSON.parse(raw) as LocalGameState;
  } catch {
    return null;
  }
}

/** Active game store used by the match flow components. */
export const activeGame = writable<LocalGameState | null>(null);
