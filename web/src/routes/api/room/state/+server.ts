import { parseCode, parseToken, readRoom } from '#lib/server/rooms.ts';
import { parseLocale, readBody } from '#lib/server/request.ts';
import type { RequestHandler } from './$types';

/** POST, because reading is also the heartbeat and the token stays out of the URL. */
export const POST: RequestHandler = async ({ request }) => {
  const body = await readBody(request);
  return Response.json(await readRoom(parseCode(body.code), parseToken(body.token), parseLocale(body.locale)));
};
