import { json, error } from '@sveltejs/kit';
import { admin, generateCode } from '$lib/server/rooms';
import { config } from '$lib/config';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request, locals }) => {
  let client;
  try {
    client = admin();
  } catch {
    throw error(503, 'Rooms not configured');
  }

  const body = await request.json().catch(() => ({}));
  const hostToken: string = body.hostToken ?? crypto.randomUUID();
  const displayName: string = (body.displayName || 'Host').slice(0, 24);

  // Generate a unique code (retry on collision).
  let code = generateCode();
  for (let i = 0; i < 5; i++) {
    const { data } = await client.from('rooms').select('id').eq('code', code).maybeSingle();
    if (!data) break;
    code = generateCode();
  }

  const { data: room, error: roomErr } = await client
    .from('rooms')
    .insert({
      code,
      host_id: locals.user?.id ?? null,
      host_token: hostToken,
      status: 'lobby',
      filters: { providers: [], region: config.defaultRegion }
    })
    .select('id, code')
    .single();

  if (roomErr || !room) {
    console.error('room/create insert failed:', roomErr);
    throw error(500, `Room insert failed: ${roomErr?.message ?? 'unknown'}`);
  }

  const { error: partErr } = await client.from('room_participants').insert({
    room_id: room.id,
    user_id: locals.user?.id ?? null,
    participant_token: hostToken,
    display_name: displayName,
    is_host: true
  });
  if (partErr) {
    console.error('room/create participant insert failed:', partErr);
    throw error(500, `Participant insert failed: ${partErr.message}`);
  }

  return json({ code: room.code, hostToken });
};
