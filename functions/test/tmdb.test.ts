import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import type { Fetch } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { tmdbAuth, tmdbLanguage, toAired, toDetails, toEpisodes, toImdb, toMovie, toSeasons, toWatch, watchRegion } from '../src/tmdb.js';
import { Dictionary } from '../src/fuzzy.js';
import { handleTmdb, type ImdbRating, type TmdbDeps, type TmdbResponse } from '../src/tmdb_handler.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

const dune = {
  id: 438631,
  title: 'Dune',
  original_title: 'Dune',
  release_date: '2021-09-15',
  poster_path: '/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
  backdrop_path: '/iopYFB1b6Bh7FWZh3onQhph1sih.jpg',
  genre_ids: [878, 12],
  vote_average: 7.8,
  vote_count: 12000,
  overview: 'Paul Atreides llega a Arrakis.',
};

const duneDetails = {
  ...dune,
  genre_ids: undefined,
  genres: [{ id: 878, name: 'Ciencia ficción' }, { id: 12, name: 'Aventura' }],
  runtime: 155,
  tagline: 'Más allá del miedo, el destino espera.',
  imdb_id: 'tt1160419',
  'watch/providers': {
    results: {
      CL: {
        link: 'https://www.themoviedb.org/movie/438631/watch?locale=CL',
        flatrate: [
          { provider_name: 'Max', logo_path: '/max.jpg', display_priority: 2 },
          { provider_name: 'Netflix', logo_path: '/nf.jpg', display_priority: 1 },
        ],
        rent: [{ provider_name: 'Apple TV', logo_path: '/a.jpg', display_priority: 3 }],
      },
    },
  },
  credits: {
    crew: [
      { job: 'Director', name: 'Denis Villeneuve' },
      { job: 'Writer', name: 'Jon Spaihts' },
      { job: 'Director', name: 'Denis Villeneuve' },
    ],
    cast: [
      { name: 'Zendaya', character: 'Chani', order: 2, profile_path: '/z.jpg' },
      { name: 'Timothée Chalamet', character: 'Paul Atreides', order: 0, profile_path: '/t.jpg' },
    ],
  },
};

const breakingBad = {
  id: 1396,
  name: 'Breaking Bad',
  original_name: 'Breaking Bad',
  first_air_date: '2008-01-20',
  poster_path: '/bb.jpg',
  genre_ids: [18, 80],
  vote_average: 8.9,
  vote_count: 14000,
  media_type: 'tv',
  episode_run_time: [47],
  number_of_seasons: 5,
  number_of_episodes: 62,
  created_by: [{ name: 'Vince Gilligan' }],
  external_ids: { imdb_id: 'tt0903747' },
  last_episode_to_air: { air_date: '2013-09-29', season_number: 5, episode_number: 16, runtime: 55 },
  next_episode_to_air: null,
};

describe('mapping', () => {
  it('maps a movie onto Sunny genre keys', () => {
    expect(toMovie(dune)).toEqual({
      id: 438631,
      kind: 'movie',
      title: 'Dune',
      originalTitle: null,
      year: 2021,
      poster: '/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
      backdrop: '/iopYFB1b6Bh7FWZh3onQhph1sih.jpg',
      genres: ['cienciaFiccion', 'aventura'],
      rating: 78,
      summary: 'Paul Atreides llega a Arrakis.',
      releaseDate: '2021-09-15',
    });
  });

  it('keeps the original title only when it differs, drops adult and broken rows', () => {
    expect(toMovie({ ...dune, title: 'El viaje de Chihiro', original_title: '千と千尋の神隠し' })?.originalTitle).toBe('千と千尋の神隠し');
    expect(toMovie({ ...dune, adult: true })).toBeNull();
    expect(toMovie({ title: 'no id' })).toBeNull();
    expect(toMovie({ id: 1, title: 'X' })).toEqual({
      id: 1, kind: 'movie', title: 'X', originalTitle: null, year: null, poster: null, backdrop: null, genres: [], rating: null, summary: null, releaseDate: null,
    });
  });

  it('mixed lists: movies and series, never people', () => {
    expect(toMovie({ ...dune, media_type: 'movie' })?.kind).toBe('movie');
    expect(toMovie(breakingBad)).toMatchObject({ kind: 'tv', title: 'Breaking Bad', year: 2008, genres: ['drama', 'crimen'] });
    expect(toMovie({ id: 5, name: 'Zendaya', media_type: 'person' })).toBeNull();
    // Two in one: "Sci-Fi & Fantasy".
    expect(toMovie({ ...breakingBad, genre_ids: [10765] })?.genres).toEqual(['cienciaFiccion', 'fantasia']);
  });

  it('a few votes give no rating', () => {
    expect(toMovie({ ...dune, vote_count: 3 })?.rating).toBeNull();
  });

  it('details: directors once, cast in billing order, IMDb rating', () => {
    const d = toDetails(duneDetails, { rating: 8, votes: 900000 })!;
    expect(d.genres).toEqual(['cienciaFiccion', 'aventura']);
    expect(d.directors).toEqual(['Denis Villeneuve']);
    expect(d.cast.map((c) => c.name)).toEqual(['Timothée Chalamet', 'Zendaya']);
    expect(d.runtime).toBe(155);
    expect(d.imdbId).toBe('tt1160419');
    expect(d.imdbRating).toBe(8);
    expect(d.releaseDate).toBe('2021-09-15');
  });

  it('where to watch it, in the asked country', () => {
    const w = toWatch(duneDetails['watch/providers'], 'CL')!;
    expect(w.stream.map((p) => p.name)).toEqual(['Netflix', 'Max']);
    expect(w.rent[0]).toEqual({ name: 'Apple TV', logo: '/a.jpg' });
    expect(w.link).toContain('locale=CL');
    expect(toWatch(duneDetails['watch/providers'], 'MX')).toBeNull();
    expect(toWatch({ results: { CL: {} } }, 'CL')).toBeNull();
    expect(watchRegion('mx')).toBe('MX');
    expect(watchRegion(undefined)).toBe('CL');
    expect(watchRegion('chile')).toBe('CL');
    expect(toDetails(duneDetails, null, 'CL')!.watch?.stream).toHaveLength(2);
  });

  it('OMDb: rating and votes, or nothing', () => {
    expect(toImdb({ imdbRating: '8.0', imdbVotes: '912,345', Response: 'True' })).toEqual({ rating: 8, votes: 912345 });
    expect(toImdb({ imdbRating: 'N/A', imdbVotes: 'N/A' })).toEqual({ rating: null, votes: null });
    expect(toImdb({ Response: 'False', Error: 'Incorrect IMDb ID.' })).toBeNull();
  });

  it('language and credential', () => {
    expect(tmdbLanguage('es-CL')).toBe('es-MX');
    expect(tmdbLanguage('en')).toBe('en-US');
    expect(tmdbLanguage('ja')).toBe('ja-JP');
    expect(tmdbLanguage(undefined)).toBe('es-MX');
    expect(tmdbAuth('eyJhbGciOi.x.y').headers.Authorization).toBe('Bearer eyJhbGciOi.x.y');
    expect(tmdbAuth('abc123').param).toBe('abc123');
  });
});

describe('handler', () => {
  function deps(fetch: Fetch, omdb = 'omdbkey'): TmdbDeps {
    return {
      fetch,
      credential: () => 'v3key',
      omdbKey: () => omdb,
      cache: new TtlCache<TmdbResponse>(100),
      imdbCache: new TtlCache<ImdbRating>(100),
      limiter: new RateLimiter(100, 100),
      // Its own tests: fuzzy.test.ts.
      knownTitles: () => new Dictionary(async () => []),
    };
  }
  const get = (path: string, query: Record<string, string> = {}) => ({ method: 'GET', path, query, ip: '1.2.3.4' });

  it('lists take a page and say how many there are', async () => {
    const fetch = vi.fn<Fetch>(async () => res(200, { results: [dune], total_pages: 900 }));
    const out = await handleTmdb(get('/search', { q: 'dune', page: '3' }), deps(fetch));
    expect(fetch.mock.calls[0]![0]).toContain('page=3');
    expect(out.body).toMatchObject({ page: 3, totalPages: 50 });
  });

  it('a mixed search finds people too, on its first page', async () => {
    const nolan = { id: 525, name: 'Christopher Nolan', media_type: 'person', known_for_department: 'Directing', known_for: [] };
    const fetch = vi.fn<Fetch>(async () => res(200, { results: [{ ...dune, media_type: 'movie' }, nolan], total_pages: 2 }));
    const first = await handleTmdb(get('/search', { q: 'nolan' }), deps(fetch));
    expect(first.body).toMatchObject({ results: [{ title: 'Dune' }], people: [{ id: 525, department: 'directing' }] });
    const second = await handleTmdb(get('/search', { q: 'nolan', page: '2' }), deps(fetch));
    expect(second.body).not.toHaveProperty('people');
    const movies = await handleTmdb(get('/search', { q: 'nolan', type: 'movie' }), deps(fetch));
    expect(movies.body).not.toHaveProperty('people');
  });

  it('a genre to explore: both kinds in turn, each with its own ids', async () => {
    const fetch = vi.fn<Fetch>(async (url) =>
      res(200, {
        results: String(url).includes('/discover/tv') ? [{ ...breakingBad }] : [dune, { ...dune, id: 2, title: 'Dos' }],
        total_pages: 7,
        total_results: 130,
      }),
    );
    const out = await handleTmdb(get('/discover', { genre: 'aventura' }), deps(fetch));
    const urls = fetch.mock.calls.map((c) => String(c[0]));
    expect(urls.find((u) => u.includes('/discover/movie'))).toContain('with_genres=12');
    expect(urls.find((u) => u.includes('/discover/tv'))).toContain('with_genres=10759');
    const body = out.body as { results: { title: string; kind: string }[]; totalPages: number };
    expect(body.results.map((r) => r.title)).toEqual(['Dune', 'Breaking Bad', 'Dos']);
    expect(body.totalPages).toBe(7);
    expect(body).toMatchObject({ total: 260 });
    // Terror has no series genre in TMDB: movies only. An unknown one: no.
    await handleTmdb(get('/discover', { genre: 'terror' }), deps(fetch));
    expect((await handleTmdb(get('/discover', { genre: 'nada' }), deps(fetch))).status).toBe(400);
  });

  it('people: found by name, or the popular ones', async () => {
    const zendaya = {
      id: 505710,
      name: 'Zendaya',
      profile_path: '/z.jpg',
      known_for_department: 'Acting',
      known_for: [{ title: 'Dune' }, { name: 'Euphoria' }],
    };
    const fetch = vi.fn<Fetch>(async () => res(200, { results: [zendaya, { name: '' }], total_pages: 1 }));
    const found = await handleTmdb(get('/people', { q: 'Zendaya' }), deps(fetch));
    expect(String(fetch.mock.calls[0]![0])).toContain('/search/person?');
    expect(found.body).toMatchObject({
      people: [{ id: 505710, name: 'Zendaya', photo: '/z.jpg', department: 'acting', knownFor: ['Dune', 'Euphoria'] }],
    });
    await handleTmdb(get('/people'), deps(fetch));
    expect(String(fetch.mock.calls[1]![0])).toContain('/person/popular?');
  });

  it("someone's titles: each once, the most seen first, not as themselves", async () => {
    const fetch = vi.fn<Fetch>(async () =>
      res(200, {
        id: 505710,
        name: 'Zendaya',
        combined_credits: {
          cast: [
            { ...dune, media_type: 'movie', character: 'Chani', vote_count: 12000 },
            { ...breakingBad, id: 9, name: 'Euphoria', media_type: 'tv', character: 'Rue', vote_count: 20000 },
            { id: 77, name: 'Late Show', media_type: 'tv', genre_ids: [10767], character: 'Self', vote_count: 99999 },
          ],
          crew: [
            { ...dune, media_type: 'movie', job: 'Producer', vote_count: 12000 },
            { ...dune, id: 5, title: 'Cinco', media_type: 'movie', job: 'Executive Producer', vote_count: 3 },
            { ...dune, id: 5, title: 'Cinco', media_type: 'movie', job: 'Director', vote_count: 3 },
          ],
        },
      }),
    );
    const out = await handleTmdb(get('/person', { id: '505710' }), deps(fetch));
    const body = out.body as { person: { name: string }; results: { title: string; role: string }[] };
    expect(body.person.name).toBe('Zendaya');
    expect(body.results.map((r) => [r.title, r.role])).toEqual([
      ['Euphoria', 'Rue'],
      ['Dune', 'Chani'],
      ['Cinco', 'Director'],
    ]);
  });

  it('where titles stream, for the posters: remembered one by one', async () => {
    const fetch = vi.fn<Fetch>(async (url) =>
      res(200, {
        results: {
          CL: String(url).includes('/movie/1/')
            ? { flatrate: [{ provider_name: 'Netflix', logo_path: '/nf.jpg', display_priority: 1 }], free: [{ provider_name: 'Pluto TV', logo_path: '/p.jpg' }] }
            : { rent: [{ provider_name: 'Apple TV', logo_path: '/a.jpg' }] },
        },
      }),
    );
    const d = deps(fetch);
    const out = await handleTmdb(get('/providers', { items: 'movie:1,tv:2,bad', region: 'cl' }), d);
    expect(out.body).toEqual({
      providers: {
        'movie:1': [
          { name: 'Netflix', logo: '/nf.jpg' },
          { name: 'Pluto TV', logo: '/p.jpg' },
        ],
        'tv:2': [],
      },
    });
    await handleTmdb(get('/providers', { items: 'movie:1', region: 'CL' }), d);
    expect(fetch).toHaveBeenCalledTimes(2);
    expect((await handleTmdb(get('/providers', { items: 'x' }), d)).status).toBe(400);
  });

  it("a movie's length or a series' episodes, for Buscar: remembered one by one", async () => {
    const fetch = vi.fn<Fetch>(async (url) =>
      res(200, String(url).includes('/movie/1?') ? { runtime: 86 } : String(url).includes('/tv/2?') ? { number_of_episodes: 62 } : { runtime: 0 }),
    );
    const d = deps(fetch);
    const out = await handleTmdb(get('/facts', { items: 'movie:1,tv:2,movie:3,bad' }), d);
    expect(out.body).toEqual({
      facts: { 'movie:1': { runtime: 86 }, 'tv:2': { episodes: 62 }, 'movie:3': {} },
    });
    await handleTmdb(get('/facts', { items: 'movie:1' }), d);
    expect(fetch).toHaveBeenCalledTimes(3);
    expect((await handleTmdb(get('/facts', { items: 'x' }), d)).status).toBe(400);
  });

  it('one title that fails among several: the answer is kept only a little while', async () => {
    const fetch = vi.fn<Fetch>(async (url) => (String(url).includes('/movie/1') ? res(401, {}) : res(200, { results: {}, number_of_episodes: 62 })));
    for (const [path, name] of [['/providers', 'providers'], ['/facts', 'facts']] as const) {
      const out = await handleTmdb(get(path, { items: 'movie:1,tv:2', region: 'CL' }), deps(fetch));
      expect(Object.keys((out.body as Record<string, object>)[name]!)).toEqual(['tv:2']);
      expect(out.maxAge).toBe(600);
      expect((await handleTmdb(get(path, { items: 'tv:2', region: 'CL' }), deps(fetch))).maxAge).toBe(3600);
    }
  });

  it('searches in the app language, and caches', async () => {
    const fetch = vi.fn<Fetch>(async () => res(200, { results: [dune, { title: 'broken' }] }));
    const d = deps(fetch);
    const out = await handleTmdb(get('/search', { q: 'Dune', lang: 'es' }), d);
    expect(out.status).toBe(200);
    expect((out.body as { results: unknown[] }).results).toHaveLength(1);
    const url = fetch.mock.calls[0]![0];
    expect(url).toContain('/search/multi?');
    expect(url).toContain('language=es-MX');
    expect(url).toContain('query=dune');
    expect(url).toContain('include_adult=false');
    expect(url).toContain('api_key=v3key');
    await handleTmdb(get('/search', { q: 'dune ', lang: 'es' }), d);
    expect(fetch).toHaveBeenCalledTimes(1);
  });

  it('a movie brings its IMDb rating, asked to OMDb once', async () => {
    const fetch = vi.fn<Fetch>(async (url) =>
      url.includes('omdbapi') ? res(200, { imdbRating: '8.0', imdbVotes: '900,000' }) : res(200, duneDetails),
    );
    const d = deps(fetch);
    const out = await handleTmdb(get('/movie', { id: '438631' }), d);
    const movie = (out.body as { movie: { imdbRating: number; directors: string[] } }).movie;
    expect(movie.imdbRating).toBe(8);
    expect(movie.directors).toEqual(['Denis Villeneuve']);
    expect(fetch.mock.calls[0]![0]).toContain('append_to_response=credits%2Cexternal_ids%2Cwatch%2Fproviders');
    // Another language is another TMDB answer, but the same IMDb rating.
    await handleTmdb(get('/movie', { id: '438631', lang: 'en' }), d);
    expect(fetch.mock.calls.filter(([u]) => u.includes('omdbapi'))).toHaveLength(1);
  });

  it("IMDb's own dataset comes first; OMDb only for what it lacks", async () => {
    const fetch = vi.fn<Fetch>(async (url) =>
      url.includes('omdbapi') ? res(200, { imdbRating: '7.0', imdbVotes: '10' }) : res(200, duneDetails),
    );
    const known = { get: vi.fn(async () => ({ rating: 8.1, votes: 1000 })) };
    const a = await handleTmdb(get('/movie', { id: '1' }), { ...deps(fetch), imdb: known });
    expect((a.body as { movie: { imdbRating: number } }).movie.imdbRating).toBe(8.1);
    expect(fetch.mock.calls.some(([u]) => u.includes('omdbapi'))).toBe(false);

    const unknown = { get: vi.fn(async () => null) };
    const b = await handleTmdb(get('/movie', { id: '2' }), { ...deps(fetch), imdb: unknown });
    expect((b.body as { movie: { imdbRating: number } }).movie.imdbRating).toBe(7);
  });

  it('the region picks where to watch, and is part of the cache key', async () => {
    const fetch = vi.fn<Fetch>(async () => res(200, duneDetails));
    const d = deps(fetch, '-');
    const cl = await handleTmdb(get('/movie', { id: '1', region: 'CL' }), d);
    const mx = await handleTmdb(get('/movie', { id: '1', region: 'MX' }), d);
    expect((cl.body as { movie: { watch: unknown } }).movie.watch).not.toBeNull();
    expect((mx.body as { movie: { watch: unknown } }).movie.watch).toBeNull();
    expect(fetch).toHaveBeenCalledTimes(2);
  });

  it('without OMDb, or when it fails, the movie still comes', async () => {
    const noKey = vi.fn<Fetch>(async () => res(200, duneDetails));
    const a = await handleTmdb(get('/movie', { id: '1' }), deps(noKey, '-'));
    expect((a.body as { movie: { imdbRating: null } }).movie.imdbRating).toBeNull();
    expect(noKey).toHaveBeenCalledTimes(1);

    const broken = vi.fn<Fetch>(async (url) => (url.includes('omdbapi') ? res(500, {}) : res(200, duneDetails)));
    const b = await handleTmdb(get('/movie', { id: '1' }), deps(broken));
    expect(b.status).toBe(200);
    expect((b.body as { movie: { title: string } }).movie.title).toBe('Dune');
  });

  it('an unknown movie is null, not an error', async () => {
    const out = await handleTmdb(get('/movie', { id: '9' }), deps(vi.fn<Fetch>(async () => res(404, {}))));
    expect(out).toMatchObject({ status: 200, body: { movie: null } });
  });

  it('recommendations and trending', async () => {
    const fetch = vi.fn<Fetch>(async () => res(200, { results: [dune] }));
    const d = deps(fetch);
    await handleTmdb(get('/similar', { id: '438631' }), d);
    await handleTmdb(get('/trending'), d);
    expect(fetch.mock.calls[0]![0]).toContain('/movie/438631/recommendations');
    expect(fetch.mock.calls[1]![0]).toContain('/trending/all/week');
  });

  it('a title by its IMDb id: a movie, a series or none', async () => {
    const bodies = [
      { movie_results: [{ ...dune, media_type: 'movie' }], tv_results: [], person_results: [] },
      { movie_results: [], tv_results: [{ id: 1396, name: 'Breaking Bad', media_type: 'tv' }] },
      { movie_results: [], tv_results: [] },
    ];
    const fetch = vi.fn<Fetch>(async () => res(200, bodies.shift()));
    const d = deps(fetch);
    const ask = async (id: string) => handleTmdb(get('/find', { id }), d);
    expect((await ask('tt1160419')).body).toMatchObject({ results: [{ id: 438631, kind: 'movie' }] });
    expect(fetch.mock.calls[0]![0]).toContain('/find/tt1160419?');
    expect(fetch.mock.calls[0]![0]).toContain('external_source=imdb_id');
    expect((await ask('tt0903747')).body).toMatchObject({ results: [{ id: 1396, kind: 'tv' }] });
    expect((await ask('tt9999999')).body).toEqual({ results: [] });
    // Asked before: not again. Not an id: not at all.
    await ask('tt1160419');
    expect((await ask('../movie/1')).status).toBe(400);
    expect(fetch).toHaveBeenCalledTimes(3);
  });

  it('a series: its own endpoint, seasons, episodes and creators', async () => {
    const fetch = vi.fn<Fetch>(async () => res(200, breakingBad));
    const out = await handleTmdb(get('/tv', { id: '1396' }), { ...deps(fetch, '-'), imdb: { get: async () => ({ rating: 9.5, votes: 2000000 }) } });
    const tv = (out.body as { movie: Record<string, unknown> }).movie;
    expect(fetch.mock.calls[0]![0]).toContain('/tv/1396?');
    expect(tv).toMatchObject({
      kind: 'tv', title: 'Breaking Bad', year: 2008, seasons: 5, episodes: 62, runtime: 47,
      directors: ['Vince Gilligan'], imdbId: 'tt0903747', imdbRating: 9.5,
      genres: ['drama', 'crimen'],
      lastAired: { date: '2013-09-29', season: 5, episode: 16 },
      nextAir: null,
    });
  });

  it('an airing series: its next episode day; odd summaries are dropped', () => {
    expect(toAired({ air_date: '2026-12-12', season_number: 2, episode_number: 3 })).toEqual({
      date: '2026-12-12', season: 2, episode: 3,
    });
    expect(toAired({ air_date: '' })).toBeNull();
    expect(toAired({ air_date: 'soon' })).toBeNull();
    expect(toAired(null)).toBeNull();
    expect(toAired({ air_date: '2026-12-12' })).toEqual({ date: '2026-12-12', season: null, episode: null });
  });

  it('a type narrows search, trending and recommendations', async () => {
    const fetch = vi.fn<Fetch>(async () => res(200, { results: [{ ...breakingBad, media_type: undefined }] }));
    const d = deps(fetch);
    const s = await handleTmdb(get('/search', { q: 'breaking', type: 'tv' }), d);
    expect((s.body as { results: { kind: string }[] }).results[0]!.kind).toBe('tv');
    await handleTmdb(get('/trending', { type: 'tv' }), d);
    await handleTmdb(get('/similar', { id: '1396', type: 'tv' }), d);
    expect(fetch.mock.calls.map(([u]) => u.split('?')[0])).toEqual([
      'https://api.themoviedb.org/3/search/tv',
      'https://api.themoviedb.org/3/trending/tv/week',
      'https://api.themoviedb.org/3/tv/1396/recommendations',
    ]);
  });

  it('bad requests, upstream failures and the rate limit', async () => {
    const fetch = vi.fn<Fetch>(async () => res(500, {}));
    const d = deps(fetch);
    expect((await handleTmdb(get('/search', { q: 'a' }), d)).status).toBe(400);
    expect((await handleTmdb(get('/movie', { id: 'x' }), d)).status).toBe(400);
    expect((await handleTmdb(get('/nope'), d)).status).toBe(404);
    expect((await handleTmdb({ ...get('/trending'), method: 'POST' }, d)).status).toBe(405);
    expect((await handleTmdb(get('/trending'), d)).status).toBe(502);
    const slow = { ...deps(fetch), limiter: new RateLimiter(1, 0) };
    await handleTmdb(get('/search', { q: 'uno' }), slow);
    expect((await handleTmdb(get('/search', { q: 'dos' }), slow)).status).toBe(429);
  });

  it('a series lists its seasons; a season, its named episodes', async () => {
    const seasons = [
      { season_number: 0, name: 'Especiales', episode_count: 3 },
      { season_number: 2, name: 'Temporada 2', episode_count: 13, air_date: '2009-03-08', poster_path: '/s2.jpg' },
      { season_number: 1, name: 'Temporada 1', episode_count: 7, air_date: '2008-01-20' },
      { season_number: 3, name: 'Por venir', episode_count: 0 },
    ];
    expect(toSeasons(seasons)).toEqual([
      { number: 1, name: 'Temporada 1', episodes: 7, airDate: '2008-01-20', poster: null },
      { number: 2, name: 'Temporada 2', episodes: 13, airDate: '2009-03-08', poster: '/s2.jpg' },
    ]);
    expect(toSeasons(null)).toEqual([]);
    const fetch = vi.fn<Fetch>(async (url) =>
      String(url).includes('/season/')
        ? res(200, {
            episodes: [
              { episode_number: 2, name: 'El gato está en la bolsa', air_date: '2008-01-27', runtime: 48, still_path: '/e2.jpg', overview: '' },
              { episode_number: 1, name: 'Piloto', air_date: '2008-01-20', runtime: 58 },
            ],
          })
        : res(200, { ...breakingBad, seasons }),
    );
    const d = deps(fetch, '-');
    const tv = (await handleTmdb(get('/tv', { id: '1396' }), d)).body as { movie: { seasonList: unknown[] } };
    expect(tv.movie.seasonList).toHaveLength(2);
    const out = await handleTmdb(get('/season', { id: '1396', n: '1', lang: 'es' }), d);
    expect(fetch.mock.calls.at(-1)![0]).toContain('/tv/1396/season/1?');
    expect((out.body as { episodes: unknown[] }).episodes).toEqual([
      { number: 1, name: 'Piloto', airDate: '2008-01-20', runtime: 58, still: null, overview: null },
      { number: 2, name: 'El gato está en la bolsa', airDate: '2008-01-27', runtime: 48, still: '/e2.jpg', overview: null },
    ]);
    expect(toEpisodes({})).toEqual([]);
    expect((await handleTmdb(get('/season', { id: '1396', n: 'x' }), d)).status).toBe(400);
  });

  it("without IMDb's file read, a ficha isn't kept a day without its rating", async () => {
    const fetch = vi.fn<Fetch>(async () => res(200, breakingBad));
    const unread = { size: 0, get: async () => null };
    expect((await handleTmdb(get('/tv', { id: '1396' }), { ...deps(fetch, '-'), imdb: unread })).maxAge).toBe(600);
    // Read, and not in it: it has none.
    const read = { size: 9, get: async () => null };
    expect((await handleTmdb(get('/tv', { id: '1396' }), { ...deps(fetch, '-'), imdb: read })).maxAge).toBe(86400);
  });

  it('free and free with ads: one service, once', () => {
    const w = toWatch({ results: { CL: { free: [{ provider_name: 'Pluto TV' }], ads: [{ provider_name: 'Pluto TV' }, { provider_name: 'Tubi' }] } } }, 'CL');
    expect(w?.free.map((p) => p.name)).toEqual(['Pluto TV', 'Tubi']);
  });

  it("a ficha doesn't wait long for IMDb, and isn't kept long without it", async () => {
    vi.useFakeTimers();
    try {
      const fetch = vi.fn<Fetch>(async () => res(200, breakingBad));
      const never = { get: () => new Promise<null>(() => {}) };
      const pending = handleTmdb(get('/tv', { id: '1396' }), { ...deps(fetch, '-'), imdb: never });
      await vi.advanceTimersByTimeAsync(1300);
      const out = await pending;
      expect(out.status).toBe(200);
      expect((out.body as { movie: { imdbRating: unknown } }).movie.imdbRating).toBeNull();
      expect(out.maxAge).toBe(600);
    } finally {
      vi.useRealTimers();
    }
  });
});
