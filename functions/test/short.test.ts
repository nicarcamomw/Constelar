import { beforeEach, describe, expect, it, vi } from 'vitest';

import { browseKey, browseQuery, isShortWorld, parseBrowse } from '../src/browse.js';
import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse, resetBrowseMemory } from '../src/handler.js';
import { type Fetch, TwitchToken } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { discoverParams, movieBrowseKey, parseMovieBrowse } from '../src/tmdb_browse.js';
import { handleTmdb, type ImdbRating, type TmdbDeps, type TmdbResponse } from '../src/tmdb_handler.js';

const NOW = Date.UTC(2026, 11, 7);
const H = 3600;
const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});
const get = (query: Record<string, string>) => ({ method: 'GET', path: '/browse', query, ip: '1.2.3.4' });

describe('short worlds', () => {
  beforeEach(() => resetBrowseMemory());

  it('are read, and nonsense refused', () => {
    expect(parseBrowse({ length: 'short' })!.short).toBe(true);
    expect(parseBrowse({})!.short).toBe(false);
    expect(parseBrowse({ length: 'long' })).toBeNull();
    expect(browseKey(parseBrowse({ length: 'short' })!)).not.toBe(browseKey(parseBrowse({})!));
  });

  it('one only rushed through is not short', () => {
    expect(isShortWorld({ game_id: 1, hastily: 3 * H })).toBe(true);
    expect(isShortWorld({ game_id: 1, hastily: 3 * H, normally: 6 * H })).toBe(true);
    expect(isShortWorld({ game_id: 1, hastily: 3 * H, normally: 60 * H })).toBe(false);
    expect(isShortWorld({ hastily: 3 * H })).toBe(false);
  });

  it('none known: nothing, never everything', () => {
    const f = parseBrowse({ length: 'short' })!;
    expect(browseQuery(f, new Map(), NOW / 1000)).toContain('id = 0');
    expect(browseQuery(f, new Map(), NOW / 1000, null, [4, 5])).toContain('id = (4,5)');
  });

  const deps = (times: () => ReturnType<typeof res>) => {
    const fetch = vi.fn<Fetch>(async (url) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      if (url.endsWith('/game_time_to_beats')) return times();
      return res(200, [{ id: 1, name: 'Journey', game_type: 0 }]);
    });
    let now = NOW;
    const d: IgdbDeps = {
      fetch,
      token: new TwitchToken(fetch, () => 'id', () => 'secret'),
      clientId: () => 'id',
      cache: new TtlCache<IgdbResponse>(100),
      limiter: new RateLimiter(20, 1),
      now: () => now,
    };
    const asked = (what: string) => fetch.mock.calls.filter(([u]) => u.endsWith(what)).map(([, o]) => String(o?.body));
    return { d, asked, later: (ms: number) => (now += ms) };
  };

  it('come with how long they take; asked for once a day', async () => {
    const { d, asked, later } = deps(() =>
      res(200, [
        { game_id: 1, hastily: 2 * H, count: 90 },
        { game_id: 2, hastily: 4 * H, normally: 80 * H, count: 80 },
      ]),
    );
    const out = await handleIgdb(get({ length: 'short', platforms: 'pc' }), d);
    expect(out.body).toMatchObject({ length: 'short', results: [{ id: 1, timeToBeat: { main: 2 } }] });
    expect(asked('/games')[0]).toContain('id = (1)');
    expect(asked('/games')[0]).toContain('platforms = (6,14,3)');
    expect(asked('/games')[0]).toContain('game_modes = (1)');
    await handleIgdb(get({ length: 'short', platforms: 'xbox' }), d);
    expect(asked('/game_time_to_beats')).toHaveLength(1);
    later(25 * H * 1000);
    await handleIgdb(get({ length: 'short', platforms: 'mobile' }), d);
    expect(asked('/game_time_to_beats')).toHaveLength(2);
    expect((await handleIgdb(get({ era: '2010s' }), d)).body).not.toHaveProperty('length');
  });

  it('their times failing is a failure, and the next one asks again', async () => {
    let fail = true;
    const { d } = deps(() => (fail ? res(400, {}) : res(200, [{ game_id: 1, hastily: 2 * H }])));
    expect((await handleIgdb(get({ length: 'short' }), d)).status).toBe(502);
    fail = false;
    expect((await handleIgdb(get({ length: 'short' }), d)).status).toBe(200);
  });
});

describe('short films', () => {
  it('ask TMDB for their length, each kind its own', () => {
    const f = parseMovieBrowse({ length: 'short' }, 50)!;
    expect(discoverParams(f, 'movie', 'CL', new Date(NOW))['with_runtime.lte']).toBe('100');
    expect(discoverParams(f, 'tv', 'CL', new Date(NOW))['with_runtime.lte']).toBe('30');
    const any = parseMovieBrowse({}, 50)!;
    expect(discoverParams(any, 'movie', 'CL', new Date(NOW))).not.toHaveProperty(['with_runtime.lte']);
    expect(movieBrowseKey(f, 'es', 'CL')).not.toBe(movieBrowseKey(any, 'es', 'CL'));
    expect(parseMovieBrowse({ length: 'x' }, 50)).toBeNull();
  });

  it('with words, keeps those that are; said back', async () => {
    const minutes: Record<string, unknown> = { 1: 92, 2: 160, 3: null };
    const fetch = vi.fn(async (u: string) => {
      const url = new URL(u);
      const id = /\/movie\/(\d+)$/.exec(url.pathname)?.[1];
      if (id) return res(200, { id: Number(id), runtime: minutes[id] });
      if (url.pathname.endsWith('/search/movie')) {
        return res(200, {
          results: [1, 2, 3].map((n) => ({ id: n, title: `Elf ${n}`, poster_path: '/p.jpg', vote_count: 500 })),
          total_pages: 1,
        });
      }
      return res(200, { results: [] });
    });
    const d = {
      fetch,
      credential: () => 'k',
      omdbKey: () => '',
      cache: new TtlCache<TmdbResponse>(100),
      imdbCache: new TtlCache<ImdbRating>(100),
      limiter: new RateLimiter(10, 1),
      now: () => NOW,
    } as unknown as TmdbDeps;
    const out = await handleTmdb(get({ q: 'elf', length: 'short', type: 'movie' }), d);
    expect(out.body).toMatchObject({ length: 'short' });
    expect((out.body as { results: { id: number }[] }).results.map((r) => r.id)).toEqual([1]);
  });
});
