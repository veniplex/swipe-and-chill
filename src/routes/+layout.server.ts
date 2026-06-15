import type { LayoutServerLoad } from './$types';

export const load: LayoutServerLoad = async ({ locals }) => {
  const user = locals.user;
  const meta = user?.user_metadata ?? {};
  const identityData = user?.identities?.[0]?.identity_data ?? {};
  const avatarUrl =
    (meta.avatar_url as string) ||
    (meta.picture as string) ||
    (identityData.avatar_url as string) ||
    (identityData.picture as string) ||
    null;
  return {
    session: locals.session,
    user: user
      ? {
          id: user.id,
          email: user.email ?? null,
          username:
            (meta.full_name as string) ||
            (meta.name as string) ||
            user.email?.split('@')[0] ||
            'You',
          avatarUrl
        }
      : null
  };
};
