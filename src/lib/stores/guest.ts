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
