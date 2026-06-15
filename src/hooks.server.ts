import { createServerClient } from '@supabase/ssr';
import { env as priv } from '$env/dynamic/private';
import { env as pub } from '$env/dynamic/public';
import type { Handle } from '@sveltejs/kit';

/**
 * Wires a request-scoped Supabase client onto `event.locals`. Degrades
 * gracefully when env is missing so the local matcher still works offline.
 */
export const handle: Handle = async ({ event, resolve }) => {
  const url = pub.PUBLIC_SUPABASE_URL;
  const anon = pub.PUBLIC_SUPABASE_ANON_KEY;

  if (!url || !anon) {
    event.locals.supabase = null as never;
    event.locals.safeGetSession = async () => ({ session: null, user: null });
    event.locals.session = null;
    event.locals.user = null;
    return resolve(event);
  }

  event.locals.supabase = createServerClient(url, anon, {
    cookies: {
      getAll: () => event.cookies.getAll(),
      setAll: (cookiesToSet: { name: string; value: string; options: Record<string, unknown> }[]) => {
        for (const { name, value, options } of cookiesToSet) {
          event.cookies.set(name, value, { ...options, path: '/' });
        }
      }
    }
  });

  event.locals.safeGetSession = async () => {
    const {
      data: { session }
    } = await event.locals.supabase.auth.getSession();
    if (!session) return { session: null, user: null };
    // Validate the JWT with the auth server (getUser) before trusting it.
    const {
      data: { user },
      error
    } = await event.locals.supabase.auth.getUser();
    if (error) return { session: null, user: null };
    return { session, user };
  };

  const { session, user } = await event.locals.safeGetSession();
  event.locals.session = session;
  event.locals.user = user;

  // service-role secret is intentionally only read in dedicated server endpoints.
  void priv.SUPABASE_SERVICE_ROLE_KEY;

  return resolve(event, {
    filterSerializedResponseHeaders: (name) => name === 'content-range' || name === 'x-supabase-api-version'
  });
};
