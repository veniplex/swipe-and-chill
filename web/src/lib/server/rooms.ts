/** Room orchestration. Every client talks to rooms through these functions. */
import { error } from '@sveltejs/kit';
import { TMDB_DEFAULT_REGION } from '$app/env/private';
import { CODE_LENGTH, MAX_PLAYERS } from '#lib/constants.ts';
import { evaluateRound } from '#lib/matching/room.ts';
import { titleKey, type Decision, type Locale, type MediaType, type Preferences, type ResultCard, type RoomOutcome, type RoomPhase, type RoomState, type SessionFilters } from '#lib/types.ts';
import { buildResults } from './matching/build.ts';
import { admin, notifyRoom } from './supabase-admin.ts';

const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no ambiguous characters
/** Clients poll every few seconds; background tabs are throttled to once a minute. */
const OFFLINE_AFTER_MS = 90_000;
/** A reload or a brief app switch must not decide the round without that player. */
const LEAVE_GRACE_MS = 15_000;

interface RoomRow {
  id: string;
  code: string;
  status: 'lobby' | 'started';
  host_token: string;
  filters: SessionFilters;
  session_id: string | null;
}
interface PlayerRow {
  id: string;
  participant_token: string;
  display_name: string;
  is_host: boolean;
  is_online: boolean;
  last_seen_at: string;
}
interface SessionRow {
  id: string;
  result_order: ResultCard[] | null;
  outcome: RoomOutcome | null;
}
interface SwipeRow {
  participant_token: string;
  tmdb_id: number;
  media_type: MediaType;
  direction: Decision;
}

export const parseCode = (value: unknown) => {
  const code = typeof value === 'string' ? value.trim().toUpperCase() : '';
  if (code.length !== CODE_LENGTH) error(400, 'invalid_code');
  return code;
};

export const parseToken = (value: unknown) => {
  if (typeof value !== 'string' || value.length < 16 || value.length > 64) error(400, 'invalid_token');
  return value;
};

export const parseName = (value: unknown, fallback: string) =>
  (typeof value === 'string' ? value.trim().slice(0, 24) : '') || fallback;

/** Unwraps a Supabase response, turning failures into a 500 with a log line. */
function must<T>({ data, error: failure }: { data: T; error: { message: string } | null }, what: string): T {
  if (failure) {
    console.error(`${what}: ${failure.message}`);
    error(500, 'database_error');
  }
  return data;
}

function randomCode() {
  const bytes = crypto.getRandomValues(new Uint8Array(CODE_LENGTH));
  return Array.from(bytes, (b) => ALPHABET[b % ALPHABET.length]).join('');
}

const silentFor = (player: PlayerRow) => Date.now() - Date.parse(player.last_seen_at);
const isOnline = (player: PlayerRow) => player.is_online && silentFor(player) < OFFLINE_AFTER_MS;
/** Whether the round waits for this player. */
const counts = (player: PlayerRow) => silentFor(player) < (player.is_online ? OFFLINE_AFTER_MS : LEAVE_GRACE_MS);

async function findRoom(code: string): Promise<RoomRow> {
  const room = must(
    await admin()
      .from('rooms')
      .select('id, code, status, host_token, filters, session_id')
      .eq('code', code)
      .gt('expires_at', new Date().toISOString())
      .maybeSingle(),
    'find room'
  );
  if (!room) error(404, 'room_not_found');
  return room as RoomRow;
}

/** The room, plus proof that this token belongs to someone in it. */
async function enter(code: string, token: string) {
  const room = await findRoom(code);
  const players = must(
    await admin().from('room_participants').select('*').eq('room_id', room.id).order('joined_at'),
    'load players'
  ) as PlayerRow[];
  const me = players.find((p) => p.participant_token === token);
  if (!me) error(403, 'not_in_room');
  return { room, players, me };
}

async function loadSession(id: string): Promise<SessionRow> {
  return must(
    await admin().from('game_sessions').select('id, result_order, outcome').eq('id', id).single(),
    'load session'
  ) as SessionRow;
}

async function loadSwipes(sessionId: string): Promise<SwipeRow[]> {
  return must(
    await admin()
      .from('swipes')
      .select('participant_token, tmdb_id, media_type, direction')
      .eq('session_id', sessionId),
    'load swipes'
  ) as SwipeRow[];
}

async function loadPreferences(sessionId: string) {
  return must(
    await admin().from('preferences').select('participant_token, payload, hidden').eq('session_id', sessionId),
    'load preferences'
  ) as { participant_token: string; payload: Preferences; hidden: string[] }[];
}

/** What the room already agreed on, so the next round brings something new. */
async function loadMatched(roomId: string) {
  const sessions = must(
    await admin().from('game_sessions').select('outcome').eq('room_id', roomId).not('outcome', 'is', null),
    'load earlier rounds'
  ) as { outcome: RoomOutcome }[];
  return sessions.filter((s) => s.outcome.kind === 'final').flatMap((s) => s.outcome.items.map(titleKey));
}

const swipeKey = (s: SwipeRow) => titleKey({ id: s.tmdb_id, mediaType: s.media_type });

/**
 * Moves the round forward when nobody is left to wait for: deals the deck once
 * all active players are ready, and ends the round once there is a result.
 * Safe to call from several requests at once; the first write wins.
 */
async function advance(room: RoomRow, players: PlayerRow[], locale: Locale) {
  if (!room.session_id) return;
  const session = await loadSession(room.session_id);
  if (session.outcome) return;
  const active = players.filter(counts).map((p) => p.participant_token);

  if (!session.result_order) {
    const preferences = await loadPreferences(session.id);
    const ready = new Set(preferences.map((p) => p.participant_token));
    if (preferences.length === 0 || !active.every((token) => ready.has(token))) return;

    const matched = await loadMatched(room.id);
    let cards: ResultCard[];
    try {
      cards = await buildResults({
        preferences: preferences.map((p) => p.payload),
        filters: room.filters,
        hidden: { permanent: new Set(preferences.flatMap((p) => p.hidden)), temporary: new Set(matched) },
        locale
      });
    } catch (cause) {
      console.error('deck for room failed', cause);
      error(502, 'tmdb_unavailable');
    }
    const outcome: RoomOutcome | null = cards.length ? null : { kind: 'empty', items: [] };
    must(
      await admin()
        .from('game_sessions')
        .update({ result_order: cards, outcome, status: outcome ? 'finished' : 'playing' })
        .eq('id', session.id)
        .is('result_order', null),
      'store deck'
    );
    return;
  }

  const swipes = await loadSwipes(session.id);
  const outcome = evaluateRound(
    session.result_order,
    active,
    swipes.map((s) => ({ player: s.participant_token, title: swipeKey(s), decision: s.direction }))
  );
  if (!outcome) return;
  must(
    await admin().from('game_sessions').update({ outcome, status: 'finished' }).eq('id', session.id).is('outcome', null),
    'store outcome'
  );
}

async function describe(code: string, token: string): Promise<RoomState> {
  const { room, players } = await enter(code, token);
  const session = room.session_id ? await loadSession(room.session_id) : null;
  const [preferences, swipes] = session
    ? await Promise.all([loadPreferences(session.id), loadSwipes(session.id)])
    : [[], []];

  let phase: RoomPhase = 'lobby';
  if (session?.outcome) phase = 'finished';
  else if (session?.result_order) phase = 'swiping';
  else if (session) phase = 'preferences';

  return {
    code: room.code,
    phase,
    roundId: session?.id ?? null,
    filters: room.filters,
    players: players.map((p) => ({
      id: p.id,
      name: p.display_name,
      isHost: p.is_host,
      isOnline: isOnline(p),
      isMe: p.participant_token === token,
      isReady: preferences.some((x) => x.participant_token === p.participant_token),
      swiped: swipes.filter((s) => s.participant_token === p.participant_token).length
    })),
    cards: phase === 'swiping' ? (session?.result_order ?? []) : [],
    swiped: swipes.filter((s) => s.participant_token === token).map(swipeKey),
    outcome: session?.outcome ?? null
  };
}

/** Advances the round if possible, pings the others, and returns the new state. */
async function commit(code: string, token: string, locale: Locale): Promise<RoomState> {
  const { room, players } = await enter(code, token);
  await advance(room, players, locale);
  await notifyRoom(code);
  return describe(code, token);
}

export async function createRoom(token: string, name: string, userId: string | null): Promise<RoomState> {
  const db = admin();
  for (let attempt = 0; attempt < 5; attempt++) {
    const code = randomCode();
    const { data: room, error: failure } = await db
      .from('rooms')
      .insert({
        code,
        host_id: userId,
        host_token: token,
        filters: { providers: [], region: TMDB_DEFAULT_REGION }
      })
      .select('id')
      .single();
    if (failure?.code === '23505') continue; // code already taken
    const id = must({ data: room, error: failure }, 'create room')!.id;
    must(
      await db
        .from('room_participants')
        .insert({ room_id: id, user_id: userId, participant_token: token, display_name: name, is_host: true }),
      'add host'
    );
    return describe(code, token);
  }
  error(500, 'no_free_code');
}

export async function joinRoom(code: string, token: string, name: string, userId: string | null): Promise<RoomState> {
  const db = admin();
  const room = await findRoom(code);
  const players = must(
    await db.from('room_participants').select('id, participant_token').eq('room_id', room.id),
    'load players'
  )!;
  const existing = players.find((p) => p.participant_token === token);
  if (existing) {
    must(
      await db
        .from('room_participants')
        .update({ display_name: name, user_id: userId, is_online: true, last_seen_at: new Date().toISOString() })
        .eq('id', existing.id),
      'rejoin'
    );
  } else {
    if (room.status !== 'lobby') error(409, 'room_started');
    if (players.length >= MAX_PLAYERS) error(409, 'room_full');
    must(
      await db
        .from('room_participants')
        .insert({ room_id: room.id, user_id: userId, participant_token: token, display_name: name }),
      'join'
    );
  }
  await notifyRoom(code);
  return describe(code, token);
}

/** Reading the state doubles as the "still here" heartbeat. */
export async function readRoom(code: string, token: string, locale: Locale): Promise<RoomState> {
  const { room, players, me } = await enter(code, token);
  must(
    await admin()
      .from('room_participants')
      .update({ is_online: true, last_seen_at: new Date().toISOString() })
      .eq('id', me.id),
    'heartbeat'
  );
  me.is_online = true;
  me.last_seen_at = new Date().toISOString();
  await advance(room, players, locale);
  return describe(code, token);
}

/** Starts the first round, or the next one after a result. Host only. */
export async function startRound(code: string, token: string, filters: SessionFilters, locale: Locale) {
  const db = admin();
  const { room, me } = await enter(code, token);
  if (!me.is_host) error(403, 'host_only');
  if (room.session_id && !(await loadSession(room.session_id)).outcome) error(409, 'round_running');

  const session = must(
    await db.from('game_sessions').insert({ type: 'room', room_id: room.id }).select('id').single(),
    'create session'
  )!;
  must(
    await db.from('rooms').update({ status: 'started', session_id: session.id, filters }).eq('id', room.id),
    'start round'
  );
  return commit(code, token, locale);
}

export async function submitPreferences(
  code: string,
  token: string,
  preferences: Preferences,
  hidden: string[],
  locale: Locale
) {
  const { room } = await enter(code, token);
  if (!room.session_id) error(409, 'not_started');
  must(
    await admin()
      .from('preferences')
      .upsert(
        { session_id: room.session_id, participant_token: token, payload: preferences, hidden },
        { onConflict: 'session_id,participant_token' }
      ),
    'store preferences'
  );
  return commit(code, token, locale);
}

/** Records a swipe; `null` takes the last one back. */
export async function swipe(
  code: string,
  token: string,
  title: { id: number; mediaType: MediaType },
  decision: Decision | null,
  locale: Locale
) {
  const { room } = await enter(code, token);
  if (!room.session_id) error(409, 'not_started');
  const row = {
    session_id: room.session_id,
    participant_token: token,
    tmdb_id: title.id,
    media_type: title.mediaType
  };
  must(
    decision
      ? await admin()
          .from('swipes')
          .upsert({ ...row, direction: decision }, { onConflict: 'session_id,participant_token,tmdb_id,media_type' })
      : await admin().from('swipes').delete().match(row),
    'store swipe'
  );
  return commit(code, token, locale);
}

export async function leaveRoom(code: string, token: string) {
  const db = admin();
  const { room, me } = await enter(code, token);
  // The host and running games keep their row, so coming back is possible.
  if (room.status === 'lobby' && !me.is_host) {
    must(await db.from('room_participants').delete().eq('id', me.id), 'leave');
  } else {
    // The others' next poll after the grace period moves the round on.
    must(
      await db.from('room_participants').update({ is_online: false, last_seen_at: new Date().toISOString() }).eq('id', me.id),
      'leave'
    );
  }
  await notifyRoom(code);
}
