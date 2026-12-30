import { TMDB_DEFAULT_REGION } from '$app/env/private';
import { parseCode, parseToken, startRound } from '#lib/server/rooms.ts';
import { parseFilters, parseLocale, readBody } from '#lib/server/request.ts';
import type { RequestHandler } from './$types';

export const POST: RequestHandler = async ({ request }) => {
  const body = await readBody(request);
  return Response.json(
    await startRound(
      parseCode(body.code),
      parseToken(body.token),
      parseFilters(body.filters, TMDB_DEFAULT_REGION),
      parseLocale(body.locale)
    )
  );
};
