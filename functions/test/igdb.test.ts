import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse } from '../src/handler.js';
import { cleanSearch, type Fetch, gameQuery, IgdbGate, queryGames, mapGenres, mapPlatforms, mapReleases, searchQuery, toDetails, toResult, TwitchToken } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

const hollow = {
  id: 14593,
  name: 'Hollow Knight',
  cover: { image_id: 'co93cr' },
  first_release_date: 1487894400, // 2017-02-24
  genres: [{ name: 'Platform' }, { name: 'Adventure' }, { name: 'Indie' }],
  themes: [{ name: 'Action' }, { name: 'Fantasy' }],
  keywords: [{ name: 'metroidvania' }, { name: 'difficult' }],
  platforms: [{ name: 'PC (Microsoft Windows)' }, { name: 'Mac' }, { name: 'Nintendo Switch' }, { name: 'Xbox One' }, { name: 'Wii U' }],
  total_rating: 89.6,
  summary: 'A 2D action adventure.',
  game_type: 0,
};

describe('mapping', () => {
  it('maps a game onto Constelar genres and platforms', () => {
    expect(toResult(hollow)).toEqual({
      id: 14593,
      name: 'Hollow Knight',
      year: 2017,
      coverId: 'co93cr',
      genres: ['Metroidvania', 'Acción', 'Plataformas', 'Aventura', 'Indie'],
      platforms: ['PC', 'Switch', 'Xbox One', 'Retro'],
      rating: 90,
      summary: 'A 2D action adventure.',
      releaseDate: '2017-02-24',
    });
  });

  it('drops DLCs and bundles, keeps remakes', () => {
    expect(toResult({ ...hollow, game_type: 1 })).toBeNull();
    expect(toResult({ ...hollow, game_type: 3 })).toBeNull();
    expect(toResult({ ...hollow, game_type: 8 })).not.toBeNull();
  });

  it('tolerates missing fields', () => {
    expect(toResult({ id: 1, name: 'X' })).toEqual({
      id: 1, name: 'X', year: null, coverId: null, genres: [], platforms: [], rating: null, summary: null, releaseDate: null,
    });
    expect(toResult({ name: 'no id' })).toBeNull();
  });

  it('roguelite and souls-like keywords become genres', () => {
    expect(mapGenres({ keywords: [{ name: 'Roguelite' }, { name: 'souls-like' }] })).toEqual(['Soulslike', 'Roguelike']);
  });

  it('Switch 2 is not Switch', () => {
    expect(mapPlatforms([{ name: 'Nintendo Switch 2' }])).toEqual(['Switch 2']);
  });
});

describe('launch dates', () => {
  const elden = {
    ...hollow,
    id: 119133,
    name: 'Elden Ring',
    first_release_date: 1645747200, // 2022-02-25
    platforms: [{ name: 'PC (Microsoft Windows)' }, { name: 'PlayStation 5' }, { name: 'Xbox Series X|S' }],
    release_dates: [
      { date: 1645747200, human: 'Feb 25, 2022', platform: { name: 'PlayStation 5' } },
      { date: 1645833600, human: 'Feb 26, 2022', platform: { name: 'PlayStation 5' } }, // another region, later
      { date: 1645747200, human: 'Feb 25, 2022', platform: { name: 'PC (Microsoft Windows)' } },
      { human: 'TBD', platform: { name: 'Nintendo Switch 2' } },
      { date: 1645747200, platform: { name: 'Xbox Series X|S' } },
    ],
  };

  it('each platform once, at its earliest day; unknown days last, in IGDB\'s words', () => {
    expect(mapReleases(elden.release_dates)).toEqual([
      { platform: 'PC (Windows)', date: '2022-02-25', label: null },
      { platform: 'PlayStation 5', date: '2022-02-25', label: null },
      { platform: 'Xbox Series S', date: '2022-02-25', label: null },
      { platform: 'Xbox Series X', date: '2022-02-25', label: null },
      { platform: 'Nintendo Switch 2', date: null, label: 'TBD' },
    ]);
  });

  it('/game details: the launch day and every platform by its real name', () => {
    const d = toDetails(elden)!;
    expect(d.releaseDate).toBe('2022-02-25');
    expect(d.platformNames).toEqual(['PC (Windows)', 'PlayStation 5', 'Xbox Series S', 'Xbox Series X', 'Nintendo Switch 2']);
    expect(d.platforms).toEqual(['PC', 'PlayStation 5', 'Xbox Series X', 'Xbox Series S']);
    expect(toDetails({ id: 1, name: 'X' })).toMatchObject({ releaseDate: null, platformNames: [], releases: [] });
  });

  it('only /game asks IGDB for launch dates', () => {
    expect(gameQuery(1)).toContain('release_dates.date');
    expect(searchQuery('x', 10)).not.toContain('release_dates');
  });
});

describe('queries', () => {
  it('cannot break out of the search string', () => {
    expect(cleanSearch('zelda"; fields *; where id = 1')).toBe('zelda fields * where id = 1');
    expect(searchQuery('a\\"b', 10)).toContain('search "a b";');
  });
});

describe('TwitchToken', () => {
  it('caches until near expiry, refreshes once for concurrent callers', async () => {
    let now = 0;
    const fetch = vi.fn<Fetch>(async () => res(200, { access_token: `t${fetch.mock.calls.length}`, expires_in: 3600 }));
    const token = new TwitchToken(fetch, () => 'id', () => 'secret', () => now);
    const [a, b] = await Promise.all([token.get(), token.get()]);
    expect(a).toBe('t1');
    expect(b).toBe('t1');
    expect(fetch).toHaveBeenCalledTimes(1);
    now = 3540 * 1000; // a minute before expiry
    expect(await token.get()).toBe('t2');
  });
});

describe('handleIgdb', () => {
  function deps(igdbStatus = 200, rows: unknown[] = [hollow]): IgdbDeps & { fetch: ReturnType<typeof vi.fn<Fetch>> } {
    const fetch = vi.fn<Fetch>(async (url) =>
      url.startsWith('https://id.twitch.tv') ? res(200, { access_token: 'tok', expires_in: 3600 }) : res(igdbStatus, rows),
    );
    return {
      fetch,
      token: new TwitchToken(fetch, () => 'id', () => 'secret'),
      clientId: () => 'id',
      cache: new TtlCache<IgdbResponse>(100),
      limiter: new RateLimiter(2, 1),
    };
  }

  const get = (path: string, query: Record<string, string> = {}) => ({ method: 'GET', path, query, ip: '1.2.3.4' });

  it('searches, and answers repeats from the cache', async () => {
    const d = deps();
    const out = await handleIgdb(get('/search', { q: 'Hollow' }), d);
    expect(out.status).toBe(200);
    expect((out.body as { results: { name: string }[] }).results[0].name).toBe('Hollow Knight');
    await handleIgdb(get('/search', { q: 'hollow ' }), d);
    expect(d.fetch.mock.calls.filter(([u]) => u.includes('igdb.com'))).toHaveLength(1);
  });

  it('sends the token and client id to IGDB', async () => {
    const d = deps();
    await handleIgdb(get('/game', { id: '14593' }), d);
    const call = d.fetch.mock.calls.find(([u]) => u.includes('igdb.com'))!;
    expect(call[1]?.headers).toMatchObject({ 'Client-ID': 'id', Authorization: 'Bearer tok' });
    expect(call[1]?.body).toContain('where id = 14593;');
  });

  it('rejects bad input', async () => {
    const d = deps();
    expect((await handleIgdb(get('/search', { q: 'a' }), d)).status).toBe(400);
    expect((await handleIgdb(get('/game', { id: 'x' }), d)).status).toBe(400);
    expect((await handleIgdb(get('/nope'), d)).status).toBe(404);
    expect((await handleIgdb({ ...get('/search'), method: 'POST' }, d)).status).toBe(405);
  });

  it('rate limits a caller', async () => {
    const d = deps();
    await handleIgdb(get('/search', { q: 'aa' }), d);
    await handleIgdb(get('/search', { q: 'bb' }), d);
    expect((await handleIgdb(get('/search', { q: 'cc' }), d)).status).toBe(429);
  });

  it('turns upstream failures into 502 without caching them', async () => {
    const d = deps(500);
    expect((await handleIgdb(get('/trending'), d)).status).toBe(502);
    expect(d.cache.size).toBe(0);
  });

  it('similar: asks for the ids, then the games, keeping IGDB\'s order', async () => {
    const ori = { ...hollow, id: 7, name: 'Ori' };
    const dead = { ...hollow, id: 9, name: 'Dead Cells' };
    const bundle = { ...hollow, id: 11, name: 'Bundle', game_type: 3 };
    const fetch = vi.fn<Fetch>(async (url, init) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      return init?.body?.startsWith('fields similar_games;')
        ? res(200, [{ id: 14593, similar_games: [9, 11, 7] }])
        : res(200, [ori, bundle, dead]);
    });
    const d: IgdbDeps = {
      fetch,
      token: new TwitchToken(fetch, () => 'id', () => 'secret'),
      clientId: () => 'id',
      cache: new TtlCache<IgdbResponse>(100),
      limiter: new RateLimiter(5, 1),
    };
    const out = await handleIgdb(get('/similar', { id: '14593', limit: '12' }), d);
    expect(out.status).toBe(200);
    expect((out.body as { results: { name: string }[] }).results.map((g) => g.name)).toEqual(['Dead Cells', 'Ori']);
    const igdbCalls = fetch.mock.calls.filter(([u]) => u.includes('igdb.com'));
    expect(igdbCalls).toHaveLength(2);
    expect(igdbCalls[0][1]?.body).toBe('fields similar_games; where id = 14593;');
    expect(igdbCalls[1][1]?.body).toContain('where id = (9,11,7)');
    await handleIgdb(get('/similar', { id: '14593', limit: '12' }), d);
    expect(fetch.mock.calls.filter(([u]) => u.includes('igdb.com'))).toHaveLength(2);
  });

  it('similar: a game with no similar ones answers an empty list with one call', async () => {
    const d = deps(200, [{ id: 1 }]);
    const out = await handleIgdb(get('/similar', { id: '1' }), d);
    expect(out.body).toEqual({ results: [] });
    expect(d.fetch.mock.calls.filter(([u]) => u.includes('igdb.com'))).toHaveLength(1);
    expect((await handleIgdb(get('/similar', { id: '-3' }), d)).status).toBe(400);
  });
});

describe('IGDB\'s limit', () => {
  it('no more than 4 a second start; the rest wait their turn', async () => {
    vi.useFakeTimers();
    try {
      const gate = new IgdbGate(4, 8);
      const started: number[] = [];
      const all = Promise.all(
        Array.from({ length: 6 }, () => gate.run(async () => started.push(Date.now()))),
      );
      await vi.advanceTimersByTimeAsync(0);
      expect(started).toHaveLength(4);
      await vi.advanceTimersByTimeAsync(1100);
      await all;
      expect(started).toHaveLength(6);
      expect(started[4] - started[0]).toBeGreaterThanOrEqual(1000);
    } finally {
      vi.useRealTimers();
    }
  });

  it('a 429 is asked again a moment later instead of failing', async () => {
    let calls = 0;
    const fetch = vi.fn<Fetch>(async (url) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      calls++;
      return calls === 1 ? res(429, { message: 'Too Many Requests' }) : res(200, [{ id: 1, name: 'Hades' }]);
    });
    const token = new TwitchToken(fetch, () => 'id', () => 'secret');
    const rows = await queryGames(fetch, token, 'id', 'fields name;', 'games', new IgdbGate());
    expect(rows).toEqual([{ id: 1, name: 'Hades' }]);
    expect(calls).toBe(2);
  });
});
