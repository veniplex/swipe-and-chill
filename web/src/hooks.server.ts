import type { Handle } from '@sveltejs/kit/hooks';
import { PUBLIC_FIREBASE_PROJECT_ID } from '$app/env/public';
import { resolveLocale } from '#lib/i18n/locale.ts';

/**
 * Firebase's sign-in pages under this site's own address. Browsers only let a
 * sign-in without a pop-up come back if it ran there, see client/account.svelte.ts.
 */
async function signInPage({ pathname, search }: URL) {
  const page = await fetch(`https://${PUBLIC_FIREBASE_PROJECT_ID}.firebaseapp.com${pathname}${search}`);
  const headers = new Headers();
  for (const name of ['content-type', 'cache-control']) {
    const value = page.headers.get(name);
    if (value) headers.set(name, value);
  }
  return new Response(page.body, { status: page.status, headers });
}

export const handle: Handle = async ({ event, resolve }) => {
  const { pathname } = event.url;
  if (PUBLIC_FIREBASE_PROJECT_ID && event.request.method === 'GET' && /^\/__\/(auth|firebase)\//.test(pathname)) {
    return signInPage(event.url);
  }
  const lang = resolveLocale(event.cookies.get('locale'), event.request.headers.get('accept-language'));
  return resolve(event, { transformPageChunk: ({ html }) => html.replace('%lang%', lang) });
};
