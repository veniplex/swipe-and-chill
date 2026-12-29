/**
 * What the app remembers about you: matches, seen and skipped titles, streaming
 * services and your last preferences.
 *
 * Guests keep it in this browser. Signing in moves it into the account once;
 * from then on the account is the source of truth and this is a cache of it.
 * The iOS app reads and writes the same tables (ios/…/Account/Library.swift).
 */
import type { MatchKind, Preferences, ResultCard, TitleRef } from '#lib/types.ts';
import { titleKey } from '#lib/types.ts';
import { supabase } from './supabase.ts';

export interface HiddenTitle extends TitleRef {
  title: string;
  posterUrl: string | null;
  /** ISO date for "not tonight", null for "already seen". */
  expiresAt: string | null;
}

export interface MatchRecord {
  roundId: string;
  source: 'local' | 'room';
  kind: MatchKind;
  items: ResultCard[];
  createdAt: string;
}

interface Snapshot {
  ownerId: string | null;
  name: string;
  matches: MatchRecord[];
  hidden: HiddenTitle[];
  providers: number[];
  preferences: Preferences | null;
}

const STORAGE = 'sc:library';
const DAY = 24 * 60 * 60 * 1000;
const REGION = 'DE';

const empty = (): Snapshot => ({
  ownerId: null,
  name: '',
  matches: [],
  hidden: [],
  providers: [],
  preferences: null
});

const live = (title: HiddenTitle) => !title.expiresAt || Date.parse(title.expiresAt) > Date.now();

function check<T>({ data, error }: { data: T; error: unknown }): T {
  if (error) throw error;
  return data;
}

class Library {
  #data = $state<Snapshot>(empty());
  #loaded = false;
  /** Changes on their way to the account. */
  #pending = 0;
  /** Set by the layout; called when a change could not be written to the account. */
  onSyncError: () => void = () => {};

  get name() {
    return this.#data.name;
  }
  get matches() {
    return this.#data.matches;
  }
  get providers() {
    return this.#data.providers;
  }
  get preferences() {
    return this.#data.preferences;
  }
  get seen() {
    return this.#data.hidden.filter((t) => !t.expiresAt);
  }
  get skipped() {
    return this.#data.hidden.filter((t) => t.expiresAt && live(t));
  }
  hiddenKeys = () => this.#data.hidden.filter(live).map(titleKey);

  /** Reads this browser's copy. Call once, before `attach`. */
  load() {
    if (this.#loaded) return;
    this.#loaded = true;
    try {
      this.#data = { ...empty(), ...JSON.parse(localStorage.getItem(STORAGE) ?? '{}') };
      this.#data.hidden = this.#data.hidden.filter(live);
    } catch {
      this.#data = empty();
    }
  }

  #save() {
    localStorage.setItem(STORAGE, JSON.stringify(this.#data));
  }

  /** Connects the library to the signed-in user, or disconnects it. */
  async attach(user: { id: string; name: string } | null) {
    this.load();
    if (!user) {
      if (this.#data.ownerId) {
        this.#data = empty();
        this.#save();
      }
      return;
    }
    try {
      if (this.#data.ownerId === null) await this.#moveInto(user.id);
      const pulled = await this.#pull(user);
      this.#data = pulled;
      this.#save();
    } catch (cause) {
      console.error('sync failed', cause);
      this.onSyncError();
    }
  }

  /** Fetches what changed on other devices, e.g. in the iOS app. */
  async refresh() {
    const { ownerId, name } = this.#data;
    if (ownerId && !this.#pending) await this.attach({ id: ownerId, name });
  }

  async #moveInto(userId: string) {
    const { matches, hidden, providers, preferences } = this.#data;
    const db = supabase();
    const ignore = { ignoreDuplicates: true };
    const seen = hidden.filter((t) => !t.expiresAt);
    const skipped = hidden.filter((t) => t.expiresAt && live(t));
    if (matches.length) {
      check(await db.from('matches').upsert(matches.map((m) => matchRow(m, userId)), { ...ignore, onConflict: 'owner_id,round_id' }));
    }
    if (seen.length) check(await db.from('hidden_items').upsert(seen.map((t) => hiddenRow(t, userId)), ignore));
    if (skipped.length) {
      check(await db.from('temporary_hidden_items').upsert(skipped.map((t) => hiddenRow(t, userId)), ignore));
    }
    if (providers.length) {
      check(await db.from('user_streaming_providers').upsert(providers.map((id) => providerRow(id, userId)), ignore));
    }
    if (preferences) {
      check(await db.from('profiles').update({ last_preferences: preferences }).eq('id', userId).is('last_preferences', null));
    }
  }

  async #pull(user: { id: string; name: string }): Promise<Snapshot> {
    const db = supabase();
    const [profile, matches, seen, skipped, providers] = await Promise.all([
      db.from('profiles').select('username, last_preferences').eq('id', user.id).maybeSingle(),
      db.from('matches').select('round_id, session_type, kind, items, created_at').order('created_at', { ascending: false }),
      db.from('hidden_items').select('tmdb_id, media_type, title, poster_url').order('created_at', { ascending: false }),
      db.from('temporary_hidden_items').select('tmdb_id, media_type, title, poster_url, expires_at'),
      db.from('user_streaming_providers').select('provider_id')
    ]);
    const toHidden = (row: HiddenRow): HiddenTitle => ({
      id: row.tmdb_id,
      mediaType: row.media_type,
      title: row.title,
      posterUrl: row.poster_url,
      expiresAt: row.expires_at ?? null
    });
    const me = check(profile);
    return {
      ownerId: user.id,
      name: me?.username || user.name,
      preferences: (me?.last_preferences as Preferences) ?? this.#data.preferences,
      matches: (check(matches) ?? []).map((row) => ({
        roundId: row.round_id,
        source: row.session_type,
        kind: row.kind,
        items: row.items,
        createdAt: row.created_at
      })),
      hidden: [...(check(seen) ?? []), ...(check(skipped) ?? [])].map((row) => toHidden(row as HiddenRow)).filter(live),
      providers: (check(providers) ?? []).map((row) => row.provider_id)
    };
  }

  /** Saves locally right away and mirrors the change to the account, if any. */
  #commit(remote: (db: ReturnType<typeof supabase>, userId: string) => PromiseLike<{ data: unknown; error: unknown }>) {
    this.#save();
    const { ownerId } = this.#data;
    if (!ownerId) return;
    this.#pending++;
    void (async () => {
      try {
        check(await remote(supabase(), ownerId));
      } catch {
        this.onSyncError();
      } finally {
        this.#pending--;
      }
    })();
  }

  addMatch(match: Omit<MatchRecord, 'createdAt'>) {
    if (this.#data.matches.some((m) => m.roundId === match.roundId)) return;
    const record = { ...match, createdAt: new Date().toISOString() };
    this.#data.matches = [record, ...this.#data.matches];
    this.#commit((db, user) =>
      db.from('matches').upsert(matchRow(record, user), { onConflict: 'owner_id,round_id', ignoreDuplicates: true })
    );
  }

  removeMatch(roundId: string) {
    this.#data.matches = this.#data.matches.filter((m) => m.roundId !== roundId);
    this.#commit((db, user) => db.from('matches').delete().eq('owner_id', user).eq('round_id', roundId));
  }

  /** `seen` hides a title for good, `skip` for a day. */
  hide(card: TitleRef & { title: string; posterUrl: string | null }, decision: 'seen' | 'skip') {
    const title: HiddenTitle = {
      id: card.id,
      mediaType: card.mediaType,
      title: card.title,
      posterUrl: card.posterUrl,
      expiresAt: decision === 'skip' ? new Date(Date.now() + DAY).toISOString() : null
    };
    this.#data.hidden = [title, ...this.#data.hidden.filter((t) => !(titleKey(t) === titleKey(title) && !t.expiresAt === !title.expiresAt))];
    this.#commit((db, user) => db.from(tableFor(title)).upsert(hiddenRow(title, user)));
  }

  unhide(ref: TitleRef, decision: 'seen' | 'skip') {
    const gone = this.#data.hidden.filter((t) => titleKey(t) === titleKey(ref) && !t.expiresAt === (decision === 'seen'));
    if (!gone.length) return;
    this.#data.hidden = this.#data.hidden.filter((t) => !gone.includes(t));
    this.#commit((db, user) =>
      db.from(tableFor(gone[0])).delete().match({ user_id: user, tmdb_id: ref.id, media_type: ref.mediaType })
    );
  }

  clearHidden(decision: 'seen' | 'skip') {
    this.#data.hidden = this.#data.hidden.filter((t) => (decision === 'seen' ? t.expiresAt : !t.expiresAt));
    this.#commit((db, user) =>
      db.from(decision === 'seen' ? 'hidden_items' : 'temporary_hidden_items').delete().eq('user_id', user)
    );
  }

  setProvider(id: number, selected: boolean) {
    this.#data.providers = [...this.#data.providers.filter((p) => p !== id), ...(selected ? [id] : [])];
    this.#commit((db, user) =>
      selected
        ? db.from('user_streaming_providers').upsert(providerRow(id, user))
        : db.from('user_streaming_providers').delete().eq('user_id', user).eq('provider_id', id)
    );
  }

  setPreferences(preferences: Preferences) {
    this.#data.preferences = preferences;
    this.#commit((db, user) => db.from('profiles').update({ last_preferences: preferences }).eq('id', user));
  }

  setName(name: string) {
    this.#data.name = name;
    this.#commit((db, user) => db.from('profiles').update({ username: name }).eq('id', user));
  }
}

interface HiddenRow {
  tmdb_id: number;
  media_type: TitleRef['mediaType'];
  title: string;
  poster_url: string | null;
  expires_at?: string;
}

const tableFor = (title: HiddenTitle) => (title.expiresAt ? 'temporary_hidden_items' : 'hidden_items');
const providerRow = (id: number, userId: string) => ({ user_id: userId, provider_id: id, region: REGION });
const hiddenRow = (t: HiddenTitle, userId: string) => ({
  user_id: userId,
  tmdb_id: t.id,
  media_type: t.mediaType,
  title: t.title,
  poster_url: t.posterUrl,
  ...(t.expiresAt ? { expires_at: t.expiresAt } : {})
});
const matchRow = (m: MatchRecord, userId: string) => ({
  owner_id: userId,
  round_id: m.roundId,
  session_type: m.source,
  kind: m.kind,
  items: m.items,
  created_at: m.createdAt
});

export const library = new Library();
