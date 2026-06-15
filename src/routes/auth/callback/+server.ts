import { redirect } from '@sveltejs/kit';
import type { RequestHandler } from './$types';

/** Exchanges the OAuth code for a session, then sends the user to settings. */
export const GET: RequestHandler = async ({ url, locals }) => {
  const code = url.searchParams.get('code');
  const next = url.searchParams.get('next') ?? '/settings';

  if (code && locals.supabase) {
    const { error } = await locals.supabase.auth.exchangeCodeForSession(code);
    if (!error) throw redirect(303, next);
  }

  throw redirect(303, '/?auth=error');
};
