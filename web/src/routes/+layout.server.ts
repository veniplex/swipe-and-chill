import { resolveLocale } from '#lib/i18n/locale.ts';
import type { LayoutServerLoad } from './$types';

export const load: LayoutServerLoad = ({ cookies, request }) => ({
  locale: resolveLocale(cookies.get('locale'), request.headers.get('accept-language'))
});
