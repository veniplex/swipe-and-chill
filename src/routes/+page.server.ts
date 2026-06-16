import { redirect } from '@sveltejs/kit';
import type { PageServerLoad } from './$types';

/**
 * Supabase may redirect back to the Site URL (root) instead of /auth/callback
 * when /auth/callback is not in the Supabase allowed-redirect-URLs list.
 * Detect the ?code= param here and forward it to the real callback handler.
 */
export const load: PageServerLoad = async ({ url }) => {
  const code = url.searchParams.get('code');
  if (code) {
    const next = url.searchParams.get('next') ?? '/settings';
    throw redirect(302, `/auth/callback?code=${encodeURIComponent(code)}&next=${encodeURIComponent(next)}`);
  }
};
