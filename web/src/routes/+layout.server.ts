import { resolveLocale } from '#lib/i18n/locale.ts';
import type { LayoutServerLoad } from './$types';

export const load: LayoutServerLoad = async ({ locals, cookies, request }) => {
  const user = await locals.getUser();
  const meta = user?.user_metadata ?? {};
  return {
    locale: resolveLocale(cookies.get('locale'), request.headers.get('accept-language')),
    user: user && {
      id: user.id,
      email: user.email ?? null,
      name: String(meta.full_name || meta.name || user.email?.split('@')[0] || ''),
      avatarUrl: (meta.avatar_url || meta.picture || null) as string | null
    }
  };
};
