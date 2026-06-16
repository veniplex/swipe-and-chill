/** Stable anonymous identity for guest room participation (localStorage). */
import { browser } from '$app/environment';

const TOKEN_KEY = 'sc:guest:token';
const NAME_KEY = 'sc:guest:name';

export function getParticipantToken(): string {
  if (!browser) return '';
  let token = localStorage.getItem(TOKEN_KEY);
  if (!token) {
    token = crypto.randomUUID?.() ?? Math.random().toString(36).slice(2);
    localStorage.setItem(TOKEN_KEY, token);
  }
  return token;
}

export function getGuestName(): string {
  if (!browser) return '';
  return localStorage.getItem(NAME_KEY) ?? '';
}

export function setGuestName(name: string) {
  if (browser) localStorage.setItem(NAME_KEY, name);
}

/** Host secret per room, so a guest host can prove they created the room. */
export function getHostToken(code: string): string | null {
  if (!browser) return null;
  return localStorage.getItem(`sc:host:${code}`);
}
export function setHostToken(code: string, token: string) {
  if (browser) localStorage.setItem(`sc:host:${code}`, token);
}

const LAST_ROOM_KEY = 'sc:last-room';
const LAST_ROOM_TTL = 8 * 60 * 60 * 1000; // 8 hours — one film night

/** Store the last room code visited so the home screen can offer quick rejoin. */
export function setLastRoom(code: string) {
  if (!browser) return;
  localStorage.setItem(LAST_ROOM_KEY, JSON.stringify({ code, ts: Date.now() }));
}

/** Return the code if stored within TTL, otherwise null. */
export function getLastRoom(): string | null {
  if (!browser) return null;
  try {
    const raw = localStorage.getItem(LAST_ROOM_KEY);
    if (!raw) return null;
    const { code, ts } = JSON.parse(raw) as { code: string; ts: number };
    return Date.now() - ts < LAST_ROOM_TTL ? code : null;
  } catch {
    return null;
  }
}

export function clearLastRoom() {
  if (browser) localStorage.removeItem(LAST_ROOM_KEY);
}
