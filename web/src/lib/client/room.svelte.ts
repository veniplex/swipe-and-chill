/**
 * Keeps one room in sync. The server decides everything; this class fetches the
 * state, sends actions, and refetches when the server pings or the poll is due.
 */
import type { Decision, Locale, Preferences, RoomState, SessionFilters, TitleRef } from '#lib/types.ts';
import { titleKey } from '#lib/types.ts';
import { ApiError, api } from './api.ts';
import { loadFirestore } from './firebase.ts';
import { playerToken } from './identity.ts';

/** Covers for lost pings, and tells the server that this player is still here. */
const POLL_MS = 10_000;
/** One failed request, such as right after coming back to the tab, is no lost connection. */
const RETRY_MS = 1_500;

export class RoomClient {
  state = $state.raw<RoomState | null>(null);
  /** False while the server cannot be reached. */
  connected = $state(true);
  /** Set when the room is gone or this player is no longer in it. */
  lost = $state.raw<unknown>(null);

  readonly code: string;
  readonly #locale: () => Locale;
  #unsubscribe = () => {};
  #stopped = false;
  #timer: ReturnType<typeof setInterval> | undefined;
  /** Older responses must not overwrite newer ones. */
  #sent = 0;
  #applied = 0;
  #failed = false;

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
    this.#failed = false;
    if (ticket > this.#applied) {
      this.#applied = ticket;
      this.state = state;
    }
  }

  async join(name: string) {
    await this.#run(() => api.room.join(this.code, this.#token, name));
    if (this.#stopped) return;
    this.#timer = setInterval(() => void this.refresh(), POLL_MS);
    void this.#listen().catch((cause) => console.warn('no live updates, polling instead', cause));
  }

  /** The server touches this document whenever something happens in the room. */
  async #listen() {
    const { sdk, db } = await loadFirestore();
    if (this.#stopped) return;
    const refresh = () => void this.refresh();
    this.#unsubscribe = sdk.onSnapshot(sdk.doc(db, 'pings', this.code), refresh, (cause) => console.warn('live updates ended', cause));
  }

  refresh = async () => {
    try {
      await this.#run(() => api.room.state(this.code, this.#token, this.#locale()));
    } catch (cause) {
      if (cause instanceof ApiError && (cause.status === 404 || cause.status === 403)) {
        this.lost = cause;
        this.stop();
      } else if (this.#failed) this.connected = false;
      else {
        this.#failed = true;
        setTimeout(() => this.#stopped || void this.refresh(), RETRY_MS);
      }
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
    this.#stopped = true;
    this.#unsubscribe();
  }

  leave() {
    this.stop();
    this.stepOut();
  }

  /** Tells the others this player is gone for now. The next refresh undoes it. */
  stepOut() {
    if (this.state) api.room.leave(this.code, this.#token);
  }
}
