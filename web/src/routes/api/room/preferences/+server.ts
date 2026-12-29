import { parseCode, parseToken, submitPreferences } from '#lib/server/rooms.ts';
import { parseLocale, parsePreferences, parseTitleKeys, readBody } from '#lib/server/request.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
  const body = await readBody(request);
  return Response.json(
    await submitPreferences(
      parseCode(body.code),
      parseToken(body.token),
      parsePreferences(body.preferences),
      parseTitleKeys(body.hidden),
      parseLocale(body.locale)
    )
  );
};
