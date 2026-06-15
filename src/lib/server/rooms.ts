/** Server-side room orchestration helpers (service-role). */
import { getAdminClient } from './supabase-admin';
import { config } from '$lib/config';

const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no ambiguous chars

export function generateCode(len = 6): string {
  let out = '';
  const bytes = crypto.getRandomValues(new Uint8Array(len));
  for (let i = 0; i < len; i++) out += ALPHABET[bytes[i] % ALPHABET.length];
  return out;
}

export function admin() {
  const client = getAdminClient();
  if (!client) throw new Error('Supabase not configured');
  return client;
}

export const MAX_PLAYERS = config.maxRoomPlayers;
