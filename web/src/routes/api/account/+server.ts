import { error } from '@sveltejs/kit';
import { deleteAccount, requireUser } from '#lib/server/firebase.ts';
import type { RequestHandler } from './$types';

/** Deletes the account and everything in it. Both apps send their Firebase ID token. */
export const DELETE: RequestHandler = async ({ request }) => {
  const uid = await requireUser(request);
  try {
    await deleteAccount(uid);
  } catch (cause) {
    console.error('account deletion failed', cause);
    error(500, 'delete_failed');
  }
  return Response.json({ ok: true });
};
