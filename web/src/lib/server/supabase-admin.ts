/** Service-role client for room orchestration and account deletion. */
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { SUPABASE_SECRET_KEY, SUPABASE_SERVICE_ROLE_KEY } from '$app/env/private';
import { PUBLIC_SUPABASE_URL } from '$app/env/public';
import { error } from '@sveltejs/kit';

const key = SUPABASE_SECRET_KEY || SUPABASE_SERVICE_ROLE_KEY;
let client: SupabaseClient | undefined;

export function admin(): SupabaseClient {
  if (!PUBLIC_SUPABASE_URL || !key) error(503, 'supabase_not_configured');
  client ??= createClient(PUBLIC_SUPABASE_URL, key, {
    auth: { persistSession: false, autoRefreshToken: false }
  });
  return client;
}

/** Tells everyone in the room to refetch its state. Best effort: clients also poll. */
export async function notifyRoom(code: string) {
  try {
    await fetch(`${PUBLIC_SUPABASE_URL}/realtime/v1/api/broadcast`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', apikey: key },
      body: JSON.stringify({ messages: [{ topic: `room:${code}`, event: 'changed', payload: {} }] }),
      signal: AbortSignal.timeout(2000)
    });
  } catch (cause) {
    console.warn('room broadcast failed', cause);
  }
}
