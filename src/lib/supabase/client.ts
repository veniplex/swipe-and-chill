import { createBrowserClient, isBrowser } from '@supabase/ssr';
import { env } from '$env/dynamic/public';
import type { SupabaseClient } from '@supabase/supabase-js';

let client: SupabaseClient | null = null;

/** Returns a singleton browser Supabase client, or null if env is unset. */
export function getSupabase(): SupabaseClient | null {
  if (!isBrowser()) return null;
  if (client) return client;
  const url = env.PUBLIC_SUPABASE_URL;
  const anon = env.PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !anon) return null;
  client = createBrowserClient(url, anon);
  return client;
}

export const supabaseEnabled = Boolean(env.PUBLIC_SUPABASE_URL && env.PUBLIC_SUPABASE_ANON_KEY);
