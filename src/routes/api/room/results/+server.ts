import { json, error } from '@sveltejs/kit';
import { admin } from '$lib/server/rooms';
import { buildResults } from '$lib/server/matching/build';
import { hasTmdbCredentials } from '$lib/server/tmdb/client';
import type { Preferences } from '$lib/types';
import type { RequestHandler } from './$types';

/**
 * Builds the shared, ordered result set for a room once all participants have
 * submitted preferences. Idempotent: the first call computes & stores
 * result_order; later calls return the stored order so everyone swipes the same
 * deck in the same order (spec §8.12).
 */
export const POST: RequestHandler = async ({ request }) => {
  if (!hasTmdbCredentials()) throw error(503, 'TMDB not configured');
  let client;
  try {
    client = admin();
  } catch {
    throw error(503, 'Rooms not configured');
  }

  const body = await request.json().catch(() => ({}));
  const code: string = (body.code || '').toUpperCase();
  const locale = body.locale === 'en' ? 'en' : 'de';

  const { data: room } = await client
    .from('rooms')
    .select('id, session_id, filters')
    .eq('code', code)
    .maybeSingle();
  if (!room || !room.session_id) throw error(404, 'Room session not found');

  const { data: session } = await client
    .from('game_sessions')
    .select('id, result_order')
    .eq('id', room.session_id)
    .single();
  if (!session) throw error(404, 'Session not found');

  // Already built — return the shared order.
  if (session.result_order) {
    return json({ results: session.result_order });
  }

  // Gather all participants + their submitted preferences.
  const { count: participantCount } = await client
    .from('room_participants')
    .select('id', { count: 'exact', head: true })
    .eq('room_id', room.id)
    .eq('is_online', true);

  const { data: prefs } = await client
    .from('preferences')
    .select('payload')
    .eq('session_id', session.id);

  if (!prefs || prefs.length === 0 || prefs.length < (participantCount ?? 1)) {
    return json({ results: null, waiting: true });
  }

  const results = await buildResults({
    preferences: prefs.map((p) => p.payload as Preferences),
    filters: (room.filters as { providers: number[]; region: string }) ?? { providers: [], region: 'DE' },
    hidden: { permanent: new Set(), temporary: new Set() },
    locale
  });

  // Store the order; if a concurrent request already stored one, return that.
  const { data: updated } = await client
    .from('game_sessions')
    .update({ result_order: results, status: 'playing' })
    .eq('id', session.id)
    .is('result_order', null)
    .select('result_order')
    .maybeSingle();

  if (updated?.result_order) return json({ results: updated.result_order });

  const { data: fresh } = await client
    .from('game_sessions')
    .select('result_order')
    .eq('id', session.id)
    .single();
  return json({ results: fresh?.result_order ?? results });
};
