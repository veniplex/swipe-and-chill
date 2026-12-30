import { leaveRoom, parseCode, parseToken } from '#lib/server/rooms.ts';
import { readBody } from '#lib/server/request.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
  const body = await readBody(request);
  await leaveRoom(parseCode(body.code), parseToken(body.token));
  return Response.json({ ok: true });
};
