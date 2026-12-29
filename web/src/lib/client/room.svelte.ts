/**
 * Keeps one room in sync. The server decides everything; this class fetches the
 * state, sends actions, and refetches when the server pings or the poll is due.
 */
import type { RealtimeChannel } from '@supabase/supabase-js';
import type { Decision, Locale, Preferences, RoomState, SessionFilters, TitleRef } from '#lib/types.ts';
import { titleKey } from '#lib/types.ts';
import { ApiError, api } from './api.ts';
import { playerToken } from './identity.ts';
import { supabase } from './supabase.ts';

const POLL_MS = 5000;

export class RoomClient {
  state = $state.raw<RoomState | null>(null);
  /** False while the server cannot be reached. */
  connected = $state(true);
  /** Set when the room is gone or this player is no longer in it. */
  lost = $state.raw<unknown>(null);

  readonly code: string;
  readonly #locale: () => Locale;
  #channel: RealtimeChannel | undefined;
  #timer: ReturnType<typeof setInterval> | undefined;
  /** Older responses must not overwrite newer ones. */
  #sent = 0;
  #applied = 0;

  constructor(code: string, locale: () => Locale) {
    this.code = code;
    this.#locale = locale;
  }

  /** Read on use: the page is also rendered on the server, which has no storage. */
  get #token() {
    return playerToken();
  }

  async #run(request: () => Promise<RoomState>) {
    const ticket = ++this.#sent;
    const state = await request();
    this.connected = true;
    if (ticket > this.#applied) {
      this.#applied = ticket;
      this.state = state;
    }
  }

  async join(name: string) {
    await this.#run(() => api.room.join(this.code, this.#token, name));
    this.#channel = supabase()
      .channel(`room:${this.code}`)
      .on('broadcast', { event: 'changed' }, () => void this.refresh())
      .subscribe();
    this.#timer = setInterval(() => void this.refresh(), POLL_MS);
  }

  refresh = async () => {
    try {
      await this.#run(() => api.room.state(this.code, this.#token, this.#locale()));
    } catch (cause) {
      if (cause instanceof ApiError && (cause.status === 404 || cause.status === 403)) {
        this.lost = cause;
        this.stop();
      } else this.connected = false;
    }
  };

  start = (filters: SessionFilters) => this.#run(() => api.room.start(this.code, this.#token, filters, this.#locale()));

  submit = (preferences: Preferences, hidden: string[]) =>
    this.#run(() => api.room.preferences(this.code, this.#token, preferences, hidden, this.#locale()));

  /** Shown immediately, then confirmed by the server. */
  async swipe(title: TitleRef, decision: Decision | null) {
    const before = this.state;
    if (!before) return;
    const others = before.swiped.filter((key) => key !== titleKey(title));
    this.state = { ...before, swiped: decision ? [...others, titleKey(title)] : others };
    try {
      await this.#run(() => api.room.swipe(this.code, this.#token, title, decision, this.#locale()));
    } catch (cause) {
      await this.refresh();
      throw cause;
    }
  }

  stop() {
    clearInterval(this.#timer);
    void this.#channel?.unsubscribe();
  }

  leave() {
    this.stop();
    if (this.state) api.room.leave(this.code, this.#token);
  }
}
