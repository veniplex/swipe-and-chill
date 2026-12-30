/** Who this browser is in a room, with or without an account. */
const TOKEN = 'sc:token';
const NAME = 'sc:name';
const LAST_ROOM = 'sc:last-room';
const LAST_ROOM_TTL = 8 * 60 * 60 * 1000; // one movie night

export function playerToken(): string {
  let token = localStorage.getItem(TOKEN);
  if (!token) {
    token = crypto.randomUUID();
    localStorage.setItem(TOKEN, token);
  }
  return token;
}

export const guestName = {
  get: () => localStorage.getItem(NAME) ?? '',
  set: (name: string) => localStorage.setItem(NAME, name)
};

export const lastRoom = {
  get(): string | null {
    try {
      const { code, at } = JSON.parse(localStorage.getItem(LAST_ROOM) ?? '{}');
      return code && Date.now() - at < LAST_ROOM_TTL ? code : null;
    } catch {
      return null;
    }
  },
  set: (code: string) => localStorage.setItem(LAST_ROOM, JSON.stringify({ code, at: Date.now() })),
  clear: () => localStorage.removeItem(LAST_ROOM)
};
