/** Room orchestration. Every client talks to rooms through these functions. */
import { error } from '@sveltejs/kit';
import { Timestamp } from 'firebase-admin/firestore';
import { TMDB_DEFAULT_REGION } from '$app/env/private';
import { CODE_LENGTH, MAX_PLAYERS, MAX_ROOM_CARDS, REFILL_BELOW } from '#lib/constants.ts';
import { evaluateRound } from '#lib/matching/room.ts';
import { titleKey, type Decision, type Locale, type Preferences, type ResultCard, type RoomOutcome, type RoomPhase, type RoomState, type SessionFilters, type TitleRef } from '#lib/types.ts';
import { db, pingRoom } from './firebase.ts';
import { buildResults } from './matching/build.ts';

const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no ambiguous characters
const LIFETIME_MS = 24 * 60 * 60 * 1000;
/** Clients poll every few seconds; background tabs are throttled to once a minute. */
const OFFLINE_AFTER_MS = 90_000;
/** How often a poll is written down as a sign of life. */
const HEARTBEAT_MS = 30_000;
/** A reload or a brief app switch must not decide the round without that player. */
const LEAVE_GRACE_MS = 15_000;

/**
 * rooms/{code}. One document, so every step reads and writes a consistent
 * room. Players are keyed by their secret token, which never leaves the server.
 */
interface Room {
  host: string;
  filters: SessionFilters;
  players: Record<string, Player>;
  round: Round | null;
  /** Titles earlier rounds agreed on, so the next one brings something new. */
  matched: string[];
  expiresAt: Timestamp;
}
interface Player {
  id: string;
  name: string;
  joinedAt: number;
  lastSeen: number;
  hasLeft: boolean;
}
interface Round {
  id: string;
  preferences: Record<string, { answers: Preferences; hidden: string[] }>;
  cards: ResultCard[] | null;
  /** No more titles to deal. */
  isComplete: boolean;
  /** When the host's time limit ends the round. The clock starts with the first deck. */
  endsAt: number | null;
  swipes: Record<string, Record<string, Decision>>;
  outcome: RoomOutcome | null;
}

export const parseCode = (value: unknown) => {
  const code = typeof value === 'string' ? value.trim().toUpperCase() : '';
  if (code.length !== CODE_LENGTH) error(400, 'invalid_code');
  return code;
};

export const parseToken = (value: unknown) => {
  if (typeof value !== 'string' || !/^[a-z0-9][\w-]{15,63}$/i.test(value)) error(400, 'invalid_token');
  return value;
};

export const parseName = (value: unknown, fallback: string) =>
  (typeof value === 'string' ? value.trim().slice(0, 24) : '') || fallback;

function randomCode() {
  const bytes = crypto.getRandomValues(new Uint8Array(CODE_LENGTH));
  return Array.from(bytes, (b) => ALPHABET[b % ALPHABET.length]).join('');
}

const silentFor = (player: Player) => Date.now() - player.lastSeen;
const isOnline = (player: Player) => !player.hasLeft && silentFor(player) < OFFLINE_AFTER_MS;
/** Whether the round waits for this player. */
const counts = (player: Player) => silentFor(player) < (player.hasLeft ? LEAVE_GRACE_MS : OFFLINE_AFTER_MS);
const activePlayers = (room: Room) => Object.keys(room.players).filter((token) => counts(room.players[token]));

const reference = (code: string) => db().collection('rooms').doc(code);

function existing(room: Room | undefined): Room {
  if (!room || room.expiresAt.toMillis() < Date.now()) error(404, 'room_not_found');
  return room;
}

function member(room: Room, token: string): Player {
  return room.players[token] ?? error(403, 'not_in_room');
}

function newPlayer(name: string): Player {
  return { id: crypto.randomUUID(), name, joinedAt: Date.now(), lastSeen: Date.now(), hasLeft: false };
}

/** The result of the current round, once nobody is left to wait for. */
function verdict({ round, ...room }: Room): RoomOutcome | null {
  if (!round?.cards || round.outcome) return null;
  const swipes = Object.entries(round.swipes).flatMap(([player, decisions]) =>
    Object.entries(decisions).map(([title, decision]) => ({ player, title, decision }))
  );
  return evaluateRound(round.cards, activePlayers({ round, ...room }), swipes, {
    isComplete: round.isComplete,
    isTimeUp: Boolean(round.endsAt && round.endsAt <= Date.now())
  });
}

/** Changes a room. Simultaneous requests are applied one after the other. */
function change(code: string, apply: (room: Room) => void): Promise<Room> {
  return db().runTransaction(async (transaction) => {
    const room = existing((await transaction.get(reference(code))).data() as Room | undefined);
    apply(room);
    if (room.round) room.round.outcome ??= verdict(room);
    transaction.set(reference(code), room);
    return room;
  });
}

/** Whether someone is about to run out of cards. */
function needsMore(room: Room): boolean {
  const { round } = room;
  if (!round?.cards || round.outcome || round.isComplete) return false;
  const dealt = round.cards.length;
  return activePlayers(room).some((token) => dealt - Object.keys(round.swipes[token] ?? {}).length < REFILL_BELOW);
}

/** Deals the deck once all active players have answered, and more before anyone runs out. */
async function deal(code: string, room: Room, locale: Locale): Promise<Room> {
  const { round } = room;
  if (!round || (round.cards && !needsMore(room))) return room;
  const answers = Object.values(round.preferences);
  if (!round.cards && (answers.length === 0 || !activePlayers(room).every((token) => token in round.preferences))) return room;
  const dealt = round.cards ?? [];

  let cards: ResultCard[];
  try {
    cards = await buildResults({
      preferences: answers.map((a) => a.answers),
      filters: room.filters,
      hidden: { permanent: new Set(answers.flatMap((a) => a.hidden)), temporary: new Set([...room.matched, ...dealt.map(titleKey)]) },
      locale
    });
  } catch (cause) {
    console.error('deck for room failed', cause);
    if (round.cards) return room; // The next swipe or poll tries again.
    error(502, 'tmdb_unavailable');
  }
  return change(code, (latest) => {
    // Someone else's request may have been faster.
    if (latest.round?.id !== round.id || (latest.round.cards ?? []).length !== dealt.length) return;
    if (dealt.length === 0) {
      const { timeLimit } = latest.filters;
      latest.round.endsAt = timeLimit ? Date.now() + timeLimit * 60_000 : null;
      if (cards.length === 0) latest.round.outcome = { kind: 'empty', items: [] };
    }
    latest.round.cards = [...dealt, ...cards];
    latest.round.isComplete = cards.length === 0 || latest.round.cards.length >= MAX_ROOM_CARDS;
  });
}

function describe(code: string, room: Room, token: string): RoomState {
  const { round } = room;
  let phase: RoomPhase = 'lobby';
  if (round?.outcome) phase = 'finished';
  else if (round?.cards) phase = 'swiping';
  else if (round) phase = 'preferences';

  return {
    code,
    phase,
    roundId: round?.id ?? null,
    filters: room.filters,
    players: Object.entries(room.players)
      .sort(([, a], [, b]) => a.joinedAt - b.joinedAt)
      .map(([key, player]) => ({
        id: player.id,
        name: player.name,
        isHost: key === room.host,
        isOnline: isOnline(player),
        isMe: key === token,
        isReady: key in (round?.preferences ?? {}),
        swiped: Object.keys(round?.swipes[key] ?? {}).length
      })),
    cards: phase === 'swiping' ? round!.cards! : [],
    swiped: Object.keys(round?.swipes[token] ?? {}),
    outcome: round?.outcome ?? null,
    endsAt: round?.endsAt ?? null
  };
}

/** A change by someone in the room: applies it, moves the round on, tells the others. */
async function act(code: string, token: string, locale: Locale, apply: (room: Room) => void): Promise<RoomState> {
  const changed = await change(code, (room) => {
    Object.assign(member(room, token), { hasLeft: false, lastSeen: Date.now() });
    apply(room);
  });
  const room = await deal(code, changed, locale);
  await pingRoom(code);
  return describe(code, room, token);
}

/** Rooms are short-lived; whoever opens a new one clears out a few old ones. */
async function removeExpired() {
  try {
    const old = await db().collection('rooms').where('expiresAt', '<', Timestamp.now()).limit(20).select().get();
    if (old.empty) return;
    const batch = db().batch();
    for (const { id, ref } of old.docs) batch.delete(ref).delete(db().collection('pings').doc(id));
    await batch.commit();
  } catch (cause) {
    console.warn('cleaning up rooms failed', cause);
  }
}

export async function createRoom(token: string, name: string): Promise<RoomState> {
  const room: Room = {
    host: token,
    filters: { providers: [], region: TMDB_DEFAULT_REGION },
    players: { [token]: newPlayer(name) },
    round: null,
    matched: [],
    expiresAt: Timestamp.fromMillis(Date.now() + LIFETIME_MS)
  };
  await removeExpired();
  for (let attempt = 0; attempt < 5; attempt++) {
    const code = randomCode();
    const isFree = await db().runTransaction(async (transaction) => {
      if ((await transaction.get(reference(code))).exists) return false;
      transaction.set(reference(code), room);
      return true;
    });
    if (isFree) return describe(code, room, token);
  }
  error(500, 'no_free_code');
}

export async function joinRoom(code: string, token: string, name: string): Promise<RoomState> {
  const room = await change(code, (room) => {
    const known = room.players[token];
    if (known) Object.assign(known, { name, hasLeft: false, lastSeen: Date.now() });
    else {
      if (room.round) error(409, 'room_started');
      if (Object.keys(room.players).length >= MAX_PLAYERS) error(409, 'room_full');
      room.players[token] = newPlayer(name);
    }
  });
  await pingRoom(code);
  return describe(code, room, token);
}

/** Reading the state doubles as the "still here" heartbeat. */
export async function readRoom(code: string, token: string, locale: Locale): Promise<RoomState> {
  const room = existing((await reference(code).get()).data() as Room | undefined);
  const me = member(room, token);
  let latest = room;
  if (me.hasLeft || silentFor(me) > HEARTBEAT_MS || verdict(room)) {
    latest = await change(code, (room) => Object.assign(member(room, token), { hasLeft: false, lastSeen: Date.now() }));
  }
  latest = await deal(code, latest, locale);
  const hasMovedOn = latest.round?.cards?.length !== room.round?.cards?.length || Boolean(latest.round?.outcome) !== Boolean(room.round?.outcome);
  if (hasMovedOn || me.hasLeft) await pingRoom(code);
  return describe(code, latest, token);
}

/** Starts the first round, or the next one after a result. Host only. */
export const startRound = (code: string, token: string, filters: SessionFilters, locale: Locale) =>
  act(code, token, locale, (room) => {
    if (room.host !== token) error(403, 'host_only');
    if (room.round && !room.round.outcome) error(409, 'round_running');
    if (room.round?.outcome?.kind === 'final') room.matched.push(...room.round.outcome.items.map(titleKey));
    room.filters = filters;
    room.round = { id: crypto.randomUUID(), preferences: {}, cards: null, isComplete: false, endsAt: null, swipes: {}, outcome: null };
  });

export const submitPreferences = (code: string, token: string, answers: Preferences, hidden: string[], locale: Locale) =>
  act(code, token, locale, ({ round }) => {
    if (!round) error(409, 'not_started');
    round.preferences[token] = { answers, hidden };
  });

/** Records a swipe; `null` takes the last one back. */
export const swipe = (code: string, token: string, title: TitleRef, decision: Decision | null, locale: Locale) =>
  act(code, token, locale, ({ round }) => {
    if (!round) error(409, 'not_started');
    if (round.outcome) return; // decided in the meantime
    const mine = (round.swipes[token] ??= {});
    if (decision) mine[titleKey(title)] = decision;
    else delete mine[titleKey(title)];
  });

export async function leaveRoom(code: string, token: string) {
  await change(code, (room) => {
    const me = member(room, token);
    // The host and running games keep their player, so coming back is possible.
    // The others' next poll after the grace period moves the round on.
    if (room.round || room.host === token) Object.assign(me, { hasLeft: true, lastSeen: Date.now() });
    else delete room.players[token];
  });
  await pingRoom(code);
}
