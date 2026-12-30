import { beforeEach, describe, expect, it, vi } from 'vitest';

import { browseQuery, countQuery, numeralTwin, parseBrowse, rankSearch, sortPage } from '../src/browse.js';
import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse, resetBrowseMemory } from '../src/handler.js';
import { type Fetch, TwitchToken } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';

const NOW = Date.UTC(2026, 11, 7) / 1000;

describe('browse filters', () => {
  it('reads Constelar\'s words and refuses nonsense', () => {
    const f = parseBrowse({ q: ' Zelda ', platforms: 'pc,nintendo,pc', genre: 'RPG', era: '2010s', sort: 'rating' })!;
    expect(f).toMatchObject({ q: 'zelda', families: ['nintendo', 'pc'], genre: 'RPG', era: '2010s', sort: 'rating', offset: 0, limit: 24 });
    expect(parseBrowse({})!.sort).toBe('popular');
    expect(parseBrowse({ q: 'hades' })!.sort).toBe('relevance');
    expect(parseBrowse({ q: 'a' })).toBeNull();
    expect(parseBrowse({ platforms: 'dreamcast' })).toBeNull();
    expect(parseBrowse({ genre: 'Baile' })).toBeNull();
    expect(parseBrowse({ genre: 'constructor' })).toBeNull();
    expect(parseBrowse({ era: '1980s' })).toBeNull();
    expect(parseBrowse({ sort: 'random' })).toBeNull();
    expect(parseBrowse({ offset: '-1' })).toBeNull();
    expect(parseBrowse({ offset: '9999' })).toBeNull();
  });

  it('turns them into IGDB ids', () => {
    const q = browseQuery(parseBrowse({ platforms: 'playstation', genre: 'Estrategia', era: '1990s', sort: 'rating', offset: '32' })!, new Map(), NOW);
    expect(q).toContain('platforms = (167,48)');
    expect(q).toContain('(genres = (11,15,16,24,35) | themes = (41))');
    expect(q).toContain(`first_release_date >= ${Date.UTC(1990, 0, 1) / 1000}`);
    expect(q).toContain('total_rating_count >= 10');
    expect(q).toContain('sort total_rating desc;');
    expect(q).toContain('offset 32;');
    expect(q).not.toContain('search');
  });

  it('a keyword genre uses the ids IGDB gave; unknown ones match nothing', () => {
    const f = parseBrowse({ genre: 'Metroidvania' })!;
    expect(browseQuery(f, new Map([['metroidvania', 77]]), NOW)).toContain('(keywords = (77))');
    expect(browseQuery(f, new Map(), NOW)).toContain('id = 0');
  });

  it('words are searched, filtered, never sorted by IGDB', () => {
    const q = browseQuery(parseBrowse({ q: 'mario', platforms: 'nintendo', sort: 'newest' })!, new Map(), NOW);
    expect(q.startsWith('search "mario";')).toBe(true);
    expect(q).toContain('platforms = (508,130)');
    expect(q).not.toContain('sort ');
  });

  it('upcoming: soonest first, only what people wait for', () => {
    const q = browseQuery(parseBrowse({ era: 'upcoming' })!, new Map(), NOW);
    expect(q).toContain(`first_release_date > ${NOW}`);
    expect(q).toContain('hypes > 0');
    expect(q).toContain('sort first_release_date asc;');
  });

  it('counts what the same filters list, with no order nor page', () => {
    const f = parseBrowse({ platforms: 'nintendo', genre: 'RPG', sort: 'rating' })!;
    const q = countQuery(f, new Map(), NOW);
    expect(q).toMatch(/^where .*;$/);
    expect(q).toContain('platforms = (508,130)');
    expect(q).toContain('total_rating_count >= 10');
    expect(q).not.toMatch(/fields|sort |limit|offset/);
    // The very conditions of the list.
    expect(browseQuery(f, new Map(), NOW)).toContain(q.slice(0, -1));
  });

  it('a searched page is re-sorted when asked', () => {
    const rows = [
      { rating: 70, year: 2010 },
      { rating: null, year: 2024 },
      { rating: 95, year: 2001 },
    ];
    expect(sortPage(rows, 'rating').map((r) => r.rating)).toEqual([95, 70, null]);
    expect(sortPage(rows, 'newest').map((r) => r.year)).toEqual([2024, 2010, 2001]);
    expect(sortPage(rows, 'relevance')).toBe(rows);
  });
});

describe('/browse', () => {
  const res = (status: number, body: unknown) => ({
    status,
    ok: status >= 200 && status < 300,
    json: async () => body,
    text: async () => JSON.stringify(body),
  });
  const game = (id: number, extra: Record<string, unknown> = {}) => ({ id, name: `Game ${id}`, game_type: 0, ...extra });

  function deps(pageSize: number) {
    const fetch = vi.fn<Fetch>(async (url) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      if (url.endsWith('/keywords')) return res(200, [{ id: 77, slug: 'metroidvania' }]);
      return res(200, [...Array.from({ length: pageSize }, (_, i) => game(i + 1)), game(999, { game_type: 1 })]);
    });
    const d: IgdbDeps = {
      fetch,
      token: new TwitchToken(fetch, () => 'id', () => 'secret'),
      clientId: () => 'id',
      cache: new TtlCache<IgdbResponse>(100),
      limiter: new RateLimiter(10, 1),
      now: () => NOW * 1000,
    };
    return { d, fetch };
  }
  const get = (query: Record<string, string>) => ({ method: 'GET', path: '/browse', query, ip: '1.2.3.4' });

  beforeEach(() => resetBrowseMemory());

  it('a full page says where the next starts; DLCs are left out', async () => {
    const { d } = deps(31);
    const out = await handleIgdb(get({ genre: 'Metroidvania', limit: '24' }), d);
    const body = out.body as { results: { id: number }[]; next: number | null };
    expect(out.status).toBe(200);
    expect(body.results).toHaveLength(31);
    expect(body.results.some((g) => g.id === 999)).toBe(false);
    expect(body.next).toBe(32);
  });

  it('a port is shown once, as its original with every console (Cuphead)', async () => {
    const fetch = vi.fn<Fetch>(async (url) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      return res(200, [
        { id: 1, name: 'Cuphead', game_type: 0, platforms: [{ name: 'PlayStation 4' }, { name: 'Xbox One' }] },
        { id: 2, name: 'Cuphead', game_type: 11, parent_game: 1, platforms: [{ name: 'Mac' }] },
      ]);
    });
    const d: IgdbDeps = { ...deps(1).d, fetch, token: new TwitchToken(fetch, () => 'id', () => 'secret') };
    const out = await handleIgdb(get({ q: 'cuphead' }), d);
    const body = out.body as { results: { id: number; platforms: string[] }[] };
    expect(body.results.map((g) => g.id)).toEqual([1]);
    expect(body.results[0].platforms).toEqual(['PlayStation 4', 'Xbox One', 'PC']);
    const asked = String(fetch.mock.calls.find(([u]) => u.endsWith('/games'))?.[1]?.body);
    expect(asked).toContain('parent_game');
  });

  it('a short page is the last; keyword ids are asked once', async () => {
    const { d, fetch } = deps(3);
    const first = await handleIgdb(get({ genre: 'Metroidvania' }), d);
    expect((first.body as { next: number | null }).next).toBeNull();
    await handleIgdb(get({ genre: 'Metroidvania', era: '2020s' }), d);
    expect(fetch.mock.calls.filter(([u]) => u.endsWith('/keywords'))).toHaveLength(1);
    const games = fetch.mock.calls.filter(([u]) => u.endsWith('/games'));
    expect(String(games[0][1]?.body)).toContain('keywords = (77)');
  });

  it('keywords IGDB would not give: an error to try again, never "nothing" kept', async () => {
    const { d, fetch } = deps(3);
    let down = true;
    const up = fetch.getMockImplementation()!;
    fetch.mockImplementation(async (url, init) => (down && url.endsWith('/keywords') ? res(500, {}) : up(url, init)));
    expect((await handleIgdb(get({ genre: 'Metroidvania' }), d)).status).toBe(502);
    // The other genres don't need them.
    expect((await handleIgdb(get({ genre: 'RPG' }), d)).status).toBe(200);
    down = false;
    const again = await handleIgdb(get({ genre: 'Metroidvania' }), d);
    expect((again.body as { results: unknown[] }).results).toHaveLength(3);
  });

  it('/count: how many there are, asked once; words are not counted', async () => {
    const { d, fetch } = deps(3);
    const up = fetch.getMockImplementation()!;
    fetch.mockImplementation(async (url, init) => (url.endsWith('/games/count') ? res(200, { count: 412 }) : up(url, init)));
    const count = (query: Record<string, string>) => handleIgdb({ ...get(query), path: '/count' }, d);
    expect(await count({ genre: 'Metroidvania' })).toMatchObject({ status: 200, body: { total: 412 } });
    await count({ genre: 'Metroidvania' });
    const asked = fetch.mock.calls.filter(([u]) => u.endsWith('/games/count'));
    expect(asked).toHaveLength(1);
    expect(String(asked[0][1]?.body)).toContain('keywords = (77)');
    expect((await count({ q: 'mario' })).status).toBe(400);
    expect((await count({ platforms: 'n64' })).status).toBe(400);
  });

  it('/count without an answer is an error, never a zero', async () => {
    const { d } = deps(3);
    expect((await handleIgdb({ ...get({ genre: 'RPG' }), path: '/count' }, d)).status).toBe(502);
  });

  it('bad filters are a 400', async () => {
    const { d } = deps(1);
    expect((await handleIgdb(get({ platforms: 'n64' }), d)).status).toBe(400);
  });
});

describe('ranking a search', () => {
  it('the known game goes first, not IGDB\'s order', () => {
    const rows = [
      { name: 'God of Light', total_rating_count: 4 },
      { name: 'Gods of Rome', total_rating_count: 0 },
      { name: 'God of War Ragnarök', total_rating_count: 900 },
      { name: 'God of War', total_rating_count: 1600 },
      { name: 'Grand Theft Auto VI', hypes: 3000 },
    ];
    expect(rankSearch(rows, 'god of').map((r) => r.name)).toEqual([
      'God of War',
      'God of War Ragnarök',
      'Grand Theft Auto VI',
      'God of Light',
      'Gods of Rome',
    ]);
  });

  it('a fitting name beats a little more fame; accents don\'t matter', () => {
    const rows = [
      { name: 'Pokémon Legends: Arceus', total_rating_count: 40 },
      { name: 'Pokemon Go', total_rating_count: 50 },
      { name: 'Pokémon Rojo', total_rating_count: 30 },
    ];
    expect(rankSearch(rows, 'pokemon rojo')[0].name).toBe('Pokémon Rojo');
  });
});

describe('numbers in a search', () => {
  it('turns them the other way for a second look', () => {
    expect(numeralTwin('final fantasy 7')).toBe('final fantasy VII');
    expect(numeralTwin('Final Fantasy VII')).toBe('Final Fantasy 7');
    expect(numeralTwin('gta v')).toBe('gta 5');
    expect(numeralTwin('resident evil 4 remake')).toBe('resident evil IV remake');
  });

  it('leaves alone what has none, or a letter that is only a letter', () => {
    expect(numeralTwin('hollow knight')).toBeNull();
    expect(numeralTwin('v rising')).toBeNull();
    expect(numeralTwin('1942')).toBeNull();
    expect(numeralTwin('i am setsuna')).toBeNull();
  });

  it('ranks "Final Fantasy VII" first for "final fantasy 7"', () => {
    const rows = [
      { name: 'Final Fantasy VII Remake', total_rating_count: 900 },
      { name: 'Final Fantasy VII', total_rating_count: 1200 },
      { name: 'Final Fantasy VI', total_rating_count: 800 },
    ];
    expect(rankSearch(rows, 'final fantasy 7')[0].name).toBe('Final Fantasy VII');
  });
});
