import { createServerClient } from '@supabase/ssr';
import type { User } from '@supabase/supabase-js';
import type { Handle } from '@sveltejs/kit/hooks';
import { PUBLIC_SUPABASE_ANON_KEY, PUBLIC_SUPABASE_URL } from '$app/env/public';
import { resolveLocale } from '#lib/i18n/locale.ts';

export const handle: Handle = async ({ event, resolve }) => {
  const enabled = PUBLIC_SUPABASE_URL && PUBLIC_SUPABASE_ANON_KEY;

  event.locals.supabase = enabled
    ? createServerClient(PUBLIC_SUPABASE_URL, PUBLIC_SUPABASE_ANON_KEY, {
        cookies: {
          getAll: () => event.cookies.getAll().map(({ name, value }) => ({ name, value: value ?? '' })),
          setAll: (cookies) => {
            for (const { name, value, options } of cookies) {
              event.cookies.set(name, value, { ...options, path: '/' });
            }
          }
        }
      })
    : null;

  // Looked up at most once per request, and only when a route needs it.
  let user: Promise<User | null> | undefined;
  event.locals.getUser = () => {
    user ??= (async () => {
      const supabase = event.locals.supabase;
      if (!supabase) return null;
      const bearer = event.request.headers.get('authorization')?.match(/^Bearer (.+)$/i)?.[1];
      if (!bearer && !event.cookies.getAll().some((c) => c.name.startsWith('sb-'))) return null;
      const { data, error } = await supabase.auth.getUser(bearer);
      return error ? null : data.user;
    })();
    return user;
  };

  const lang = resolveLocale(event.cookies.get('locale'), event.request.headers.get('accept-language'));
  return resolve(event, { transformPageChunk: ({ html }) => html.replace('%lang%', lang) });
};
