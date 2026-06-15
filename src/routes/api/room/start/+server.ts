import { json, error } from '@sveltejs/kit';
import { admin } from '$lib/server/rooms';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request, locals }) => {
  let client;
  try {
    client = admin();
  } catch {
    throw error(503, 'Rooms not configured');
  }

  const body = await request.json().catch(() => ({}));
  const code: string = (body.code || '').toUpperCase();
  const hostToken: string = body.hostToken;
  const filters = body.filters;

  const { data: room } = await client
    .from('rooms')
    .select('id, host_id, host_token, status')
    .eq('code', code)
    .maybeSingle();
  if (!room) throw error(404, 'Room not found');

  const isHost = room.host_token === hostToken || (locals.user && room.host_id === locals.user.id);
  if (!isHost) throw error(403, 'Only the host can start');
  if (room.status !== 'lobby') throw error(409, 'Already started');

  // Create the shared game session for this room.
  const { data: session, error: sErr } = await client
    .from('game_sessions')
    .insert({ type: 'room', room_id: room.id, owner_id: room.host_id, status: 'preferences' })
    .select('id')
    .single();
  if (sErr || !session) throw error(500, 'Could not create session');

  // Lock the room and attach the session + host-chosen filters.
  await client
    .from('rooms')
    .update({
      status: 'started',
      session_id: session.id,
      filters: filters ?? room['filters' as keyof typeof room] ?? { providers: [], region: 'DE' }
    })
    .eq('id', room.id);

  return json({ ok: true, sessionId: session.id });
};
