/**
 * Service-role Supabase client for trusted server-side room orchestration.
 * NEVER expose to the client. Returns null when env is not configured.
 */
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { env as priv } from '$env/dynamic/private';
import { env as pub } from '$env/dynamic/public';

let admin: SupabaseClient | null = null;

export function getAdminClient(): SupabaseClient | null {
  if (admin) return admin;
  const url = pub.PUBLIC_SUPABASE_URL;
  // Prefer Supabase's new secret key (sb_secret_…); fall back to the legacy
  // service_role JWT so existing setups keep working.
  const key = priv.SUPABASE_SECRET_KEY || priv.SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) return null;
  admin = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
  return admin;
}
