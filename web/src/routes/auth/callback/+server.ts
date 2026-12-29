import { redirect } from '@sveltejs/kit';
import type { RequestHandler } from './$types';

/** Where Google sends the browser back to: trades the code for a session. */
export const GET: RequestHandler = async ({ url, locals }) => {
  const code = url.searchParams.get('code');
  const next = url.searchParams.get('next') ?? '/';
  // Only paths on this site; "//host" and "/\host" would leave it.
  const target = /^\/(?![/\\])/.test(next) ? next : '/';
  if (code && locals.supabase) await locals.supabase.auth.exchangeCodeForSession(code);
  redirect(303, target);
};
