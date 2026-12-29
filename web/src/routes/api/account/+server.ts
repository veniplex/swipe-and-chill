import { error } from '@sveltejs/kit';
import { admin } from '#lib/server/supabase-admin.ts';
import type { RequestHandler } from './$types';

/** Deletes the account. Profile, matches and hidden titles go with it (ON DELETE CASCADE). */
export const DELETE: RequestHandler = async ({ locals }) => {
  const user = await locals.getUser();
  if (!user) error(401, 'not_signed_in');
  const { error: failure } = await admin().auth.admin.deleteUser(user.id);
  if (failure) {
    console.error('account deletion failed:', failure.message);
    error(500, 'delete_failed');
  }
  return Response.json({ ok: true });
};
