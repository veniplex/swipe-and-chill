import { json, error } from '@sveltejs/kit';
import { admin, MAX_PLAYERS } from '$lib/server/rooms';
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
  const token: string = body.participantToken;
  const displayName: string = (body.displayName || 'Guest').slice(0, 24);
  if (!code || !token) throw error(400, 'code and participantToken required');

  const { data: room } = await client
    .from('rooms')
    .select('id, status')
    .eq('code', code)
    .maybeSingle();
  if (!room) throw error(404, 'Room not found');

  // Already in the room? Treat as a re-join (idempotent).
  const { data: existing } = await client
    .from('room_participants')
    .select('id')
    .eq('room_id', room.id)
    .eq('participant_token', token)
    .maybeSingle();

  if (!existing) {
    if (room.status !== 'lobby') throw error(409, 'Room already started');
    const { count } = await client
      .from('room_participants')
      .select('id', { count: 'exact', head: true })
      .eq('room_id', room.id);
    if ((count ?? 0) >= MAX_PLAYERS) throw error(409, 'Room full');

    await client.from('room_participants').insert({
      room_id: room.id,
      user_id: locals.user?.id ?? null,
      participant_token: token,
      display_name: displayName,
      is_host: false
    });
  } else {
    await client
      .from('room_participants')
      .update({ display_name: displayName, is_online: true })
      .eq('id', existing.id);
  }

  return json({ ok: true, status: room.status });
};
