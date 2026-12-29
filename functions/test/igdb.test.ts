import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse } from '../src/handler.js';
import { cleanSearch, datePrecision, type Fetch, foldPorts, unport, gameQuery, mapStores, IgdbGate, queryGames, mapGenres, mapPlatforms, mapReleases, searchQuery, toDetails, toResult, TwitchToken } from '../src/igdb.js';
import { Dictionary } from '../src/fuzzy.js';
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
    // By the names IGDB gives them, not the ones people use.
    for (const name of [
      'Nintendo Entertainment System',
      'Super Nintendo Entertainment System',
      'Family Computer',
      'Super Famicom',
      'PlayStation Vita',
      'Sega Mega Drive/Genesis',
    ]) {
      expect(mapPlatforms([{ name }]), name).toEqual(['Retro']);
    }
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
      { platform: 'PC (Windows)', date: '2022-02-25', label: null, precision: 'day' },
      { platform: 'PlayStation 5', date: '2022-02-25', label: null, precision: 'day' },
      { platform: 'Xbox Series S', date: '2022-02-25', label: null, precision: null },
      { platform: 'Xbox Series X', date: '2022-02-25', label: null, precision: null },
      { platform: 'Nintendo Switch 2', date: null, label: 'TBD', precision: null },
    ]);
  });

  it('/game details: the launch day and every platform by its real name', () => {
    const d = toDetails(elden)!;
    expect(d.releaseDate).toBe('2022-02-25');
    expect(d.platformNames).toEqual(['PC (Windows)', 'PlayStation 5', 'Xbox Series S', 'Xbox Series X', 'Nintendo Switch 2']);
    expect(d.platforms).toEqual(['PC', 'PlayStation 5', 'Xbox Series X', 'Xbox Series S']);
    expect(toDetails({ id: 1, name: 'X' })).toMatchObject({ releaseDate: null, platformNames: [], releases: [] });
  });

  it('says when only the year, the quarter or the month is known', () => {
    expect(datePrecision('2026')).toBe('year');
    expect(datePrecision('Q4 2026')).toBe('quarter');
    expect(datePrecision('Dec 2026')).toBe('month');
    expect(datePrecision('Dec 31, 2026')).toBe('day');
    expect(datePrecision(undefined)).toBeNull();
    const end = Date.UTC(2026, 11, 31) / 1000;
    const awaited = (human?: string) =>
      toDetails({
        ...elden,
        first_release_date: end,
        release_dates: [{ date: end, human, platform: { name: 'PlayStation 5' } }],
      })!;
    expect(awaited('2026')).toMatchObject({ releaseDate: '2026-12-31', releasePrecision: 'year' });
    expect(awaited('2026').releases[0].precision).toBe('year');
    expect(awaited('Dec 31, 2026').releasePrecision).toBe('day');
    expect(awaited().releasePrecision).toBeNull();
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
      knownGames: new Dictionary(async () => []),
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

describe('ports', () => {
  const psp = { id: 1, name: 'God of War: Chains of Olympus', game_type: 0, platforms: [{ name: 'PlayStation Portable' }] };
  const ps3 = { id: 2, name: 'God of War: Chains of Olympus', game_type: 11, parent_game: 1, platforms: [{ name: 'PlayStation 3' }] };
  const remaster = { id: 3, name: 'God of War: Chains of Olympus', game_type: 9, parent_game: 1, platforms: [{ name: 'PlayStation 4' }] };

  it('folds a port into its original, in the place of the first of the two', () => {
    const { rows, orphans } = foldPorts([{ ...ps3 }, { ...psp }]);
    expect(rows.map((r) => r.id)).toEqual([1]);
    expect(orphans.size).toBe(0);
    expect((rows[0].platforms as { name: string }[]).map((p) => p.name)).toEqual(['PlayStation Portable', 'PlayStation 3']);
  });

  it('folds by name when the original is listed without the id', () => {
    const { rows } = foldPorts([{ ...psp, id: 9 }, { ...ps3, parent_game: 77 }]);
    expect(rows.map((r) => r.id)).toEqual([9]);
  });

  it('keeps remasters and other games of the same name apart', () => {
    const doom = { id: 5, name: 'Doom', game_type: 0 };
    const { rows } = foldPorts([{ ...psp }, { ...remaster }, doom, { ...doom, id: 6 }]);
    expect(rows.map((r) => r.id)).toEqual([1, 3, 5, 6]);
  });

  it('shows the original of a port left alone, asked once', async () => {
    const asked: number[][] = [];
    const out = await unport([{ ...ps3 }, { ...ps3, id: 4, platforms: [{ name: 'PlayStation Vita' }] }], async (ids) => {
      asked.push(ids);
      return [{ ...psp, platforms: [{ name: 'PlayStation Portable' }] }];
    });
    expect(asked).toEqual([[1]]);
    expect(out.map((r) => r.id)).toEqual([1]);
    expect((out[0].platforms as { name: string }[]).map((p) => p.name)).toEqual([
      'PlayStation Portable',
      'PlayStation 3',
      'PlayStation Vita',
    ]);
  });

  it('keeps the port when its original can\'t be had', async () => {
    const out = await unport([{ ...ps3 }], async () => {
      throw new Error('down');
    });
    expect(out.map((r) => r.id)).toEqual([2]);
  });

  it('a world\'s page shows its ports\' consoles and launches, a remaster\'s not its original\'s', () => {
    const g = toDetails({
      ...psp,
      release_dates: [{ date: 1206921600, platform: { name: 'PlayStation Portable' } }],
      ports: [{ id: 2, platforms: [{ name: 'PlayStation 3' }], release_dates: [{ date: 1289952000, platform: { name: 'PlayStation 3' } }] }],
    })!;
    expect(g.platformNames).toEqual(['PlayStation Portable', 'PlayStation 3']);
    expect(g.releases.map((r) => r.platform)).toEqual(['PlayStation Portable', 'PlayStation 3']);
    const r = toDetails({ ...remaster, parent_game: { id: 1, platforms: [{ name: 'PlayStation Portable' }] } })!;
    expect(r.platformNames).toEqual(['PlayStation 4']);
  });
});

describe('saga, studio and times', () => {
  const get = (path: string, query: Record<string, string> = {}) => ({ method: 'GET', path, query, ip: '1.2.3.4' });
  function deps(answer: (endpoint: string, body: string) => unknown[]): IgdbDeps & { fetch: ReturnType<typeof vi.fn<Fetch>> } {
    const fetch = vi.fn<Fetch>(async (url, init) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      return res(200, answer(url.split('/v4/')[1], init?.body ?? ''));
    });
    return {
      fetch,
      token: new TwitchToken(fetch, () => 'id', () => 'secret'),
      clientId: () => 'id',
      cache: new TtlCache<IgdbResponse>(100),
      limiter: new RateLimiter(10, 1),
    };
  }
  const igdbCalls = (d: { fetch: ReturnType<typeof vi.fn<Fetch>> }) => d.fetch.mock.calls.filter(([u]) => u.includes('igdb.com'));

  it('saga: the series that is out, oldest first; nothing still to come, small or not a game', async () => {
    const one = { ...hollow, id: 1, name: 'Hollow Knight', total_rating_count: 900 };
    const two = { ...hollow, id: 2, name: 'Silksong', first_release_date: 1756944000, total_rating_count: 300 };
    const next = { ...hollow, id: 3, name: 'Hollow Knight 3', first_release_date: undefined, total_rating_count: 50 };
    const soon = { ...hollow, id: 4, name: 'Announced', first_release_date: 1900000000, total_rating_count: 50 };
    const tiny = { ...hollow, id: 5, name: 'A fan remix', total_rating_count: 1 };
    const bare = { ...hollow, id: 6, name: 'No cover', cover: undefined, total_rating_count: 80 };
    const mod = { ...hollow, id: 7, name: 'A mod', game_type: 5, total_rating_count: 80 };
    const d = {
      ...deps((_, body) =>
        body.startsWith('fields collections.name')
          ? [{ id: 1, collections: [{ id: 77, name: 'Hollow Knight' }], franchise: { id: 5, name: 'Team Cherry' } }]
          : [next, two, soon, tiny, bare, mod, one],
      ),
      now: () => 1766000000 * 1000,
    };
    const out = await handleIgdb(get('/saga', { id: '1' }), d);
    expect(out.status).toBe(200);
    const body = out.body as { name: string; results: { name: string }[] };
    expect(body.name).toBe('Hollow Knight');
    expect(body.results.map((g) => g.name)).toEqual(['Hollow Knight', 'Silksong']);
    const asked = String(igdbCalls(d)[1][1]?.body);
    expect(asked).toContain('where collections = (77) & version_parent = null & cover != null');
    expect(asked).toContain('first_release_date <= 1766000000');
    expect(asked).toContain('game_type = (0,4,8,9,10)');
    await handleIgdb(get('/saga', { id: '1' }), d);
    expect(igdbCalls(d)).toHaveLength(2);
  });

  it('saga: the world asked for stays, known or not', async () => {
    const mine = { ...hollow, id: 1, name: 'Mine', first_release_date: 1400000000, total_rating_count: 0 };
    const big = { ...hollow, id: 2, name: 'Big', total_rating_count: 500 };
    const d = deps((_, body) =>
      body.startsWith('fields collections.name') ? [{ id: 1, collections: [{ id: 9, name: 'S' }] }] : [big, mine],
    );
    const out = await handleIgdb(get('/saga', { id: '1' }), d);
    expect((out.body as { results: { name: string }[] }).results.map((g) => g.name)).toEqual(['Mine', 'Big']);
  });

  it('saga: the franchise when there is no series; none when the world is alone', async () => {
    const d = deps((_, body) =>
      body.startsWith('fields collections.name') ? [{ id: 1, franchises: [{ id: 5, name: 'Souls' }] }] : [hollow],
    );
    const out = await handleIgdb(get('/saga', { id: '1' }), d);
    expect(out.body).toEqual({ name: null, results: [] });
    expect(igdbCalls(d)[1][1]?.body).toContain('(franchises = (5) | franchise = 5)');
    const none = deps(() => [{ id: 2 }]);
    expect((await handleIgdb(get('/saga', { id: '2' }), none)).body).toEqual({ name: null, results: [] });
    expect(igdbCalls(none)).toHaveLength(1);
    expect((await handleIgdb(get('/saga', { id: 'x' }), none)).status).toBe(400);
  });

  it('studio: the company and the worlds it made, newest first', async () => {
    const old = { ...hollow, id: 10, name: 'Old one', first_release_date: 1000000000 };
    const d = deps((endpoint) =>
      endpoint === 'companies'
        ? [{ id: 421, name: 'Team Cherry', logo: { image_id: 'cl1' }, developed: [14593, 10], published: [99] }]
        : [old, hollow],
    );
    const out = await handleIgdb(get('/studio', { id: '421' }), d);
    const body = out.body as { studio: { name: string; logoId: string }; results: { name: string }[] };
    expect(body.studio).toMatchObject({ id: 421, name: 'Team Cherry', logoId: 'cl1' });
    expect(body.results.map((g) => g.name)).toEqual(['Hollow Knight', 'Old one']);
    expect(igdbCalls(d)[1][1]?.body).toContain('where id = (14593,10)');
  });

  it('ttb: many times in one question, by id', async () => {
    const d = deps(() => [
      { game_id: 7, hastily: 36000, normally: 72000, completely: 108000, count: 40 },
      { game_id: 9 },
    ]);
    const out = await handleIgdb(get('/ttb', { ids: '9,7,7,x' }), d);
    expect(out.body).toEqual({ times: { '7': { main: 10, extras: 20, complete: 30, count: 40 } } });
    expect(igdbCalls(d)[0][0]).toContain('game_time_to_beats');
    expect(igdbCalls(d)[0][1]?.body).toContain('where game_id = (7,9)');
    expect((await handleIgdb(get('/ttb', { ids: '' }), d)).status).toBe(400);
  });

  it('details: each company with its id', () => {
    const g = toDetails({
      ...hollow,
      involved_companies: [
        { company: { id: 421, name: 'Team Cherry' }, developer: true, publisher: true },
        { company: { id: 9, name: 'Fangamer' }, developer: false, publisher: true },
      ],
    })!;
    expect(g.developers).toEqual(['Team Cherry']);
    expect(g.companyIds).toEqual({ 'Team Cherry': 421, Fangamer: 9 });
  });
});

describe('stores', () => {
  it('finds one page per store, upgrading http and in a fixed order', () => {
    const stores = mapStores({
      websites: [
        { url: 'https://hollowknight.com' },
        { url: 'http://www.gog.com/game/hollow_knight' },
        { url: 'https://store.steampowered.com/app/367520' },
        { url: 'https://store.steampowered.com/app/999' },
        { url: 'ftp://itch.io/x' },
        { url: 'not a url' },
      ],
      external_games: [
        { url: 'https://www.nintendo.com/store/products/hollow-knight-switch/' },
        { url: 'https://store.playstation.com/en-us/product/x' },
        { uid: '12' },
      ],
    });
    expect(stores).toEqual([
      { store: 'steam', url: 'https://store.steampowered.com/app/367520' },
      { store: 'playstation', url: 'https://store.playstation.com/en-us/product/x' },
      { store: 'nintendo', url: 'https://www.nintendo.com/store/products/hollow-knight-switch/' },
      { store: 'gog', url: 'https://www.gog.com/game/hollow_knight' },
    ]);
  });

  it('is empty without links, and a look-alike host is no store', () => {
    expect(mapStores({})).toEqual([]);
    expect(mapStores({ websites: [{ url: 'https://notsteampowered.com/app/1' }, { url: 'https://fakeitch.io' }] })).toEqual([]);
  });

  it('asks IGDB for the links', () => {
    expect(gameQuery(1)).toContain('websites.url');
    expect(gameQuery(1)).toContain('external_games.url');
  });
});
