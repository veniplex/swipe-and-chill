import { createRoom, parseName, parseToken } from '#lib/server/rooms.ts';
import { readBody } from '#lib/server/request.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
  const body = await readBody(request);
  return Response.json(await createRoom(parseToken(body.token), parseName(body.name, 'Host')));
};
