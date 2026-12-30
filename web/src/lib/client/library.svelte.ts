/**
 * What the app remembers about you: matches, seen and skipped titles, streaming
 * services and your last preferences.
 *
 * Guests keep it in this browser. Signing in moves it into the account once;
 * from then on the account is the source of truth and this is a cache of it.
 * The iOS app reads and writes the same documents (ios/…/Account/FirestoreLibrary.swift):
 *
 *   users/{uid}                    name, providers, preferences, seen, skipped
 *   users/{uid}/matches/{roundId}  one match each
 */
import type { MatchKind, Preferences, ResultCard, TitleRef } from '#lib/types.ts';
import { titleKey } from '#lib/types.ts';
import { loadAuth, loadFirestore } from './firebase.ts';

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

const empty = (): Snapshot => ({
  ownerId: null,
  name: '',
  matches: [],
  hidden: [],
  providers: [],
  preferences: null
});

const live = (title: HiddenTitle) => !title.expiresAt || Date.parse(title.expiresAt) > Date.now();

type Remote = Awaited<ReturnType<typeof loadFirestore>>;

/** Firestore, once it is certain who is signed in. Earlier requests would be refused. */
async function connect(): Promise<Remote> {
  const { auth } = await loadAuth();
  await auth.authStateReady();
  return loadFirestore();
}

/** Seen and skipped titles are maps in the account's document, keyed by titleKey. Times are in milliseconds. */
interface StoredTitle {
  title: string;
  posterUrl?: string | null;
  addedAt: number;
  expiresAt?: number;
}
interface StoredMatch extends Omit<MatchRecord, 'roundId' | 'createdAt'> {
  createdAt: number;
}

const listOf = (title: { expiresAt: string | null }) => (title.expiresAt ? 'skipped' : 'seen');
const toStored = (title: HiddenTitle, addedAt = Date.now()): StoredTitle => ({
  title: title.title,
  posterUrl: title.posterUrl,
  addedAt,
  ...(title.expiresAt && { expiresAt: Date.parse(title.expiresAt) })
});
const toStoredMatch = ({ roundId: _, createdAt, ...match }: MatchRecord): StoredMatch => ({
  ...match,
  createdAt: Date.parse(createdAt)
});

/** Newest first. */
function fromStored(titles: Record<string, StoredTitle> = {}): HiddenTitle[] {
  return Object.entries(titles)
    .sort(([, a], [, b]) => b.addedAt - a.addedAt)
    .map(([key, stored]) => {
      const [mediaType, id] = key.split(':');
      return {
        id: Number(id),
        mediaType: mediaType as TitleRef['mediaType'],
        title: stored.title,
        posterUrl: stored.posterUrl ?? null,
        expiresAt: stored.expiresAt ? new Date(stored.expiresAt).toISOString() : null
      };
    });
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

  /** Adds this browser's data to the account without replacing what is there. */
  async #moveInto(userId: string) {
    const { matches, hidden, providers, preferences } = $state.snapshot(this.#data);
    const { sdk, db } = await connect();
    const user = sdk.doc(db, 'users', userId);
    const stored = (await sdk.getDoc(user)).data();
    // The first title is the newest one. An empty map would replace the account's list.
    const titles = (list: 'seen' | 'skipped') => {
      const mine = hidden.filter((t) => live(t) && listOf(t) === list);
      return mine.length ? { [list]: Object.fromEntries(mine.map((t, i) => [titleKey(t), toStored(t, Date.now() - i)])) } : {};
    };
    const batch = sdk.writeBatch(db);
    batch.set(
      user,
      {
        ...titles('seen'),
        ...titles('skipped'),
        ...(providers.length && { providers: sdk.arrayUnion(...providers) }),
        ...(preferences && !stored?.preferences && { preferences })
      },
      { merge: true }
    );
    for (const match of matches) batch.set(sdk.doc(user, 'matches', match.roundId), toStoredMatch(match));
    await batch.commit();
  }

  async #pull(user: { id: string; name: string }): Promise<Snapshot> {
    const { sdk, db } = await connect();
    const ref = sdk.doc(db, 'users', user.id);
    const [profile, matches] = await Promise.all([
      sdk.getDoc(ref),
      sdk.getDocs(sdk.query(sdk.collection(ref, 'matches'), sdk.orderBy('createdAt', 'desc')))
    ]);
    const data = profile.data() ?? {};
    const skipped = fromStored(data.skipped);
    const expired = skipped.filter((t) => !live(t));
    if (expired.length) {
      const gone = Object.fromEntries(expired.map((t) => [titleKey(t), sdk.deleteField()]));
      sdk.setDoc(ref, { skipped: gone }, { merge: true }).catch(() => {});
    }
    return {
      ownerId: user.id,
      name: data.name || user.name,
      preferences: data.preferences ?? this.#data.preferences,
      matches: matches.docs.map((doc) => {
        const match = doc.data() as StoredMatch;
        return { ...match, roundId: doc.id, createdAt: new Date(match.createdAt).toISOString() };
      }),
      hidden: [...fromStored(data.seen), ...skipped.filter(live)],
      providers: data.providers ?? []
    };
  }

  /** Saves locally right away and mirrors the change to the account, if any. */
  #commit(write: (remote: Remote, userId: string) => Promise<unknown>) {
    this.#save();
    const { ownerId } = this.#data;
    if (!ownerId) return;
    this.#pending++;
    void (async () => {
      try {
        await write(await connect(), ownerId);
      } catch {
        this.onSyncError();
      } finally {
        this.#pending--;
      }
    })();
  }

  /** Replaces one field of the account's document, or one entry of a map in it. */
  #update(path: [field: string, key?: string], value: (sdk: Remote['sdk']) => unknown) {
    const [field, key] = path;
    this.#commit(({ sdk, db }, user) => {
      const data = { [field]: key ? { [key]: value(sdk) } : value(sdk) };
      return sdk.setDoc(sdk.doc(db, 'users', user), data, { mergeFields: [new sdk.FieldPath(...(path as string[]))] });
    });
  }

  addMatch(match: Omit<MatchRecord, 'createdAt'>) {
    if (this.#data.matches.some((m) => m.roundId === match.roundId)) return;
    const record = { ...match, createdAt: new Date().toISOString() };
    this.#data.matches = [record, ...this.#data.matches];
    // Copied now: by the time Firestore is loaded, more may have changed.
    const stored = $state.snapshot(toStoredMatch(record));
    this.#commit(({ sdk, db }, user) => sdk.setDoc(sdk.doc(db, 'users', user, 'matches', record.roundId), stored));
  }

  removeMatch(roundId: string) {
    this.#data.matches = this.#data.matches.filter((m) => m.roundId !== roundId);
    this.#commit(({ sdk, db }, user) => sdk.deleteDoc(sdk.doc(db, 'users', user, 'matches', roundId)));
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
    const stored = toStored(title);
    this.#update([listOf(title), titleKey(title)], () => stored);
  }

  unhide(ref: TitleRef, decision: 'seen' | 'skip') {
    const gone = this.#data.hidden.filter((t) => titleKey(t) === titleKey(ref) && !t.expiresAt === (decision === 'seen'));
    if (!gone.length) return;
    this.#data.hidden = this.#data.hidden.filter((t) => !gone.includes(t));
    this.#update([listOf(gone[0]), titleKey(ref)], (sdk) => sdk.deleteField());
  }

  clearHidden(decision: 'seen' | 'skip') {
    this.#data.hidden = this.#data.hidden.filter((t) => (decision === 'seen' ? t.expiresAt : !t.expiresAt));
    this.#update([decision === 'seen' ? 'seen' : 'skipped'], (sdk) => sdk.deleteField());
  }

  setProvider(id: number, selected: boolean) {
    this.#data.providers = [...this.#data.providers.filter((p) => p !== id), ...(selected ? [id] : [])];
    // Not #update: replacing the field would drop the other services first.
    this.#commit(({ sdk, db }, user) =>
      sdk.setDoc(sdk.doc(db, 'users', user), { providers: selected ? sdk.arrayUnion(id) : sdk.arrayRemove(id) }, { merge: true })
    );
  }

  setPreferences(preferences: Preferences) {
    this.#data.preferences = preferences;
    const stored = $state.snapshot(preferences);
    this.#update(['preferences'], () => stored);
  }

  setName(name: string) {
    this.#data.name = name;
    this.#update(['name'], () => name);
  }
}

export const library = new Library();
