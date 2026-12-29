import { error } from '@sveltejs/kit';
import { parseCode, parseToken, swipe } from '#lib/server/rooms.ts';
import { parseLocale, readBody } from '#lib/server/request.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
  const { code, token, id, mediaType, decision, locale } = await readBody(request);
  if (!Number.isInteger(id) || (mediaType !== 'movie' && mediaType !== 'tv')) error(400, 'invalid_title');
  if (decision !== 'like' && decision !== 'skip' && decision !== 'seen' && decision !== null) {
    error(400, 'invalid_decision');
  }
  return Response.json(
    await swipe(parseCode(code), parseToken(token), { id: id as number, mediaType }, decision, parseLocale(locale))
  );
};
