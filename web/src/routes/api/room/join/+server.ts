import { joinRoom, parseCode, parseName, parseToken } from '#lib/server/rooms.ts';
import { readBody } from '#lib/server/request.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
  const body = await readBody(request);
  return Response.json(await joinRoom(parseCode(body.code), parseToken(body.token), parseName(body.name, 'Guest')));
};
