/**
 * A tiny stand-in for the TMDB API with a few dozen sample titles, so both apps
 * run without a TMDB key. Development only.
 *
 *   npm run dev:tmdb-stub          then set TMDB_API_BASE=http://localhost:5174/3
 */
import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';

const titles = JSON.parse(readFileSync(new URL('./tmdb-stub.json', import.meta.url), 'utf8'));
const PORT = 5174;

const GENRES = {
  12: ['Abenteuer', 'Adventure'], 14: ['Fantasy', 'Fantasy'], 16: ['Animation', 'Animation'],
  18: ['Drama', 'Drama'], 28: ['Action', 'Action'], 35: ['Komödie', 'Comedy'], 36: ['Historie', 'History'],
  53: ['Thriller', 'Thriller'], 80: ['Krimi', 'Crime'], 878: ['Science-Fiction', 'Science Fiction'],
  9648: ['Mystery', 'Mystery'], 10402: ['Musik', 'Music'], 10749: ['Liebesfilm', 'Romance'],
  10751: ['Familie', 'Family'], 10759: ['Action & Abenteuer', 'Action & Adventure'],
  10765: ['Sci-Fi & Fantasy', 'Sci-Fi & Fantasy']
};
const PROVIDERS = [[8, 'Netflix'], [9, 'Prime Video'], [337, 'Disney Plus'], [350, 'Apple TV'], [30, 'WOW'], [531, 'Paramount Plus'], [421, 'Joyn'], [178, 'MagentaTV']]
  .map(([provider_id, provider_name], display_priority) => ({ provider_id, provider_name, logo_path: null, display_priority }));

const inGerman = (query) => (query.get('language') ?? 'de').startsWith('de');

function listItem(t, query) {
  const movie = t.type === 'movie';
  return {
    id: t.id,
    [movie ? 'title' : 'name']: t.name,
    [movie ? 'release_date' : 'first_air_date']: `${t.year}-06-15`,
    overview: inGerman(query) ? t.de : t.en,
    poster_path: t.poster,
    backdrop_path: t.backdrop,
    genre_ids: t.genres,
    vote_average: t.rating,
    vote_count: 12000,
    popularity: 40 + (t.id % 200)
  };
}

function discover(type, query) {
  const genres = query.get('with_genres')?.split('|').map(Number);
  const number = (key, fallback) => Number(query.get(key)?.slice(0, 4) ?? fallback);
  const date = type === 'movie' ? 'primary_release_date' : 'first_air_date';
  return titles.filter(
    (t) =>
      t.type === type &&
      (!genres || t.genres.some((g) => genres.includes(g))) &&
      t.year >= number(`${date}.gte`, 0) && t.year <= number(`${date}.lte`, 9999) &&
      t.rating >= Number(query.get('vote_average.gte') ?? 0) &&
      (type === 'tv' || (t.runtime >= number('with_runtime.gte', 0) && t.runtime <= number('with_runtime.lte', 9999)))
  );
}

function route({ pathname, searchParams: query }) {
  const path = pathname.replace(/^\/3/, '');
  const page = Number(query.get('page') ?? 1);
  const list = (items) => ({ page, total_pages: 1, results: page === 1 ? items.map((t) => listItem(t, query)) : [] });

  if (path === '/trending/all/week') return list(titles);
  if (path === '/watch/providers/movie') return { results: PROVIDERS };
  const [, a, b] = path.split('/');
  if (a === 'discover') return list(discover(b, query));

  const t = titles.find((x) => x.type === a && x.id === Number(b));
  if (!t) return null;
  const region = { link: `https://www.themoviedb.org/${a}/${b}/watch`, flatrate: [PROVIDERS[t.id % 4], PROVIDERS[4 + (t.id % 4)]] };
  return {
    ...listItem(t, query),
    runtime: t.runtime,
    episode_run_time: [t.runtime],
    genres: t.genres.map((id) => ({ id, name: GENRES[id][inGerman(query) ? 0 : 1] })),
    videos: { results: [] },
    'watch/providers': { results: { DE: region, US: region } }
  };
}

createServer((req, res) => {
  const body = route(new URL(req.url, `http://localhost:${PORT}`));
  res.writeHead(body ? 200 : 404, { 'content-type': 'application/json' });
  res.end(JSON.stringify(body ?? { status_message: 'not found' }));
}).listen(PORT, 'localhost', () => console.log(`TMDB stub on http://localhost:${PORT}/3`));
