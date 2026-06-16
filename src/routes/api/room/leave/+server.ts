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

  // Look up the leaver so we can treat the host specially.
  const { data: leaver } = await client
    .from('room_participants')
    .select('id, is_host')
    .eq('room_id', room.id)
    .eq('participant_token', token)
    .maybeSingle();

  // In the lobby, a non-host leaver is fully removed. The host is only marked
  // offline so the room survives a brief navigation-away (e.g. checking the
  // home screen) and stays rejoinable. After start everyone is marked offline
  // to keep the active game state consistent (spec §8 offline handling).
  if (room.status === 'lobby' && !leaver?.is_host) {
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

  // Delete the room only when no participants remain at all (spec §8). The host
  // row persists (offline) through lobby navigation, so the room is not torn
  // down underneath a pending rejoin.
  const { count } = await client
    .from('room_participants')
    .select('id', { count: 'exact', head: true })
    .eq('room_id', room.id);
  if ((count ?? 0) === 0) {
    await client.from('rooms').delete().eq('id', room.id);
  }

  return json({ ok: true });
};
