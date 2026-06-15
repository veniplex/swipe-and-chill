import { json, error } from '@sveltejs/kit';
import { admin } from '$lib/server/rooms';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
  let client;
  try {
    client = admin();
  } catch {
    throw error(503, 'Rooms not configured');
  }

  const body = await request.json().catch(() => ({}));
  const code: string = (body.code || '').toUpperCase();
  const token: string = body.participantToken;
  if (!code || !token) throw error(400, 'code and participantToken required');

  const { data: room } = await client.from('rooms').select('id, status').eq('code', code).maybeSingle();
  if (!room) return json({ ok: true });

  // During the lobby a leaver is fully removed; after start we just mark offline
  // so the active game state stays consistent (spec §8 offline handling).
  if (room.status === 'lobby') {
    await client
      .from('room_participants')
      .delete()
      .eq('room_id', room.id)
      .eq('participant_token', token);
  } else {
    await client
      .from('room_participants')
      .update({ is_online: false })
      .eq('room_id', room.id)
      .eq('participant_token', token);
  }

  // Delete the room when the last participant leaves (spec §8).
  const { count } = await client
    .from('room_participants')
    .select('id', { count: 'exact', head: true })
    .eq('room_id', room.id);
  if ((count ?? 0) === 0) {
    await client.from('rooms').delete().eq('id', room.id);
  }

  return json({ ok: true });
};
