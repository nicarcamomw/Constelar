import { beforeEach, describe, expect, it, vi } from 'vitest';

import { browseKey, browseQuery, KEYWORD_SLUGS, parseBrowse } from '../src/browse.js';
import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse, resetBrowseMemory } from '../src/handler.js';
import { type Fetch, TwitchToken } from '../src/igdb.js';
import { keywordNamed, OCCASION_MOVIES, OCCASIONS } from '../src/occasion.js';
import { RateLimiter } from '../src/rate_limit.js';
import { movieBrowseKey, parseMovieBrowse } from '../src/tmdb_browse.js';
import { handleTmdb, type ImdbRating, type TmdbDeps, type TmdbResponse } from '../src/tmdb_handler.js';

const NOW = Date.UTC(2026, 11, 7);
const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

describe('occasions in Tsuki', () => {
  it('are read, and nonsense refused', () => {
    expect(parseBrowse({ occasion: 'christmas' })!.occasion).toBe('christmas');
    expect(parseBrowse({})!.occasion).toBeNull();
    expect(parseBrowse({ occasion: 'constructor' })).toBeNull();
    expect(browseKey(parseBrowse({ occasion: 'christmas' })!)).not.toBe(browseKey(parseBrowse({})!));
    // Every slug fits in the one question asked for them.
    expect(KEYWORD_SLUGS.length).toBeLessThanOrEqual(50);
  });

  it('ask IGDB for the keywords it knows, or a word in the name', () => {
    const f = parseBrowse({ occasion: 'christmas', platforms: 'pc' })!;
    const q = browseQuery(f, new Map([['christmas', 5], ['xmas', 6]]), NOW / 1000);
    expect(q).toContain('(keywords = (5,6) | name ~ *"christmas"*');
    expect(q).toContain('platforms = (6,14,3)');
    expect(q).toContain('themes != (42)');
    // Not one keyword known: still what says it in its name, never everything.
    expect(browseQuery(f, new Map(), NOW / 1000)).toContain('(name ~ *"christmas"*');
    for (const o of OCCASIONS) {
      expect(browseQuery(parseBrowse({ occasion: o })!, new Map(), NOW / 1000)).not.toContain('()');
    }
  });

  describe('/browse', () => {
    beforeEach(() => resetBrowseMemory());
    const deps = (keywords: () => ReturnType<typeof res>) => {
      const fetch = vi.fn<Fetch>(async (url) => {
        if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
        if (url.endsWith('/keywords')) return keywords();
        return res(200, [{ id: 1, name: 'Christmas Game', game_type: 0 }]);
      });
      const d: IgdbDeps = {
        fetch,
        token: new TwitchToken(fetch, () => 'id', () => 'secret'),
        clientId: () => 'id',
        cache: new TtlCache<IgdbResponse>(100),
        limiter: new RateLimiter(10, 1),
        now: () => NOW,
      };
      return { d, fetch };
    };
    const get = (query: Record<string, string>) => ({ method: 'GET', path: '/browse', query, ip: '1.2.3.4' });

    it('says the occasion back, and only when there is one', async () => {
      const { d, fetch } = deps(() => res(200, [{ id: 5, slug: 'christmas' }]));
      const out = await handleIgdb(get({ occasion: 'christmas' }), d);
      expect(out.body).toMatchObject({ occasion: 'christmas', results: [{ id: 1 }] });
      const asked = String(fetch.mock.calls.find(([u]) => u.endsWith('/games'))?.[1]?.body);
      expect(asked).toContain('keywords = (5)');
      expect((await handleIgdb(get({ era: '2010s' }), d)).body).not.toHaveProperty('occasion');
    });

    it('the keywords failing is a failure, not a poorer answer kept', async () => {
      let fail = true;
      const { d } = deps(() => (fail ? res(500, {}) : res(200, [{ id: 5, slug: 'christmas' }])));
      expect((await handleIgdb(get({ occasion: 'christmas' }), d)).status).toBe(502);
      fail = false;
      expect((await handleIgdb(get({ occasion: 'christmas' }), d)).status).toBe(200);
    });
  });
});

describe('occasions in Sunny', () => {
  const movie = (id: number, title: string) => ({
    id,
    title,
    release_date: '2003-11-07',
    vote_average: 7,
    vote_count: 500,
    genre_ids: [35],
    media_type: 'movie',
    popularity: 1,
  });
  const deps = (fetch: Fetch): TmdbDeps => ({
    fetch,
    credential: () => 'v3key',
    omdbKey: () => '-',
    cache: new TtlCache<TmdbResponse>(100),
    imdbCache: new TtlCache<ImdbRating>(100),
    limiter: new RateLimiter(100, 100),
    now: () => NOW,
  });
  const get = (query: Record<string, string>) => ({ method: 'GET', path: '/browse', query, ip: '1.2.3.4' });

  /** A TMDB that knows [known] keywords, and one page of titles. */
  const tmdb = (known: Record<string, number>, extra: (url: URL) => unknown = () => null) =>
    vi.fn<Fetch>(async (raw) => {
      const url = new URL(String(raw));
      if (url.pathname.endsWith('/search/keyword')) {
        const q = url.searchParams.get('query')!;
        // As TMDB does: whatever holds the words, the exact one anywhere.
        return res(200, {
          results: [{ id: 999, name: `${q} party` }, ...(q in known ? [{ id: known[q], name: q }] : [])],
        });
      }
      return res(200, extra(url) ?? { results: [movie(1, 'Elf')], total_pages: 3 });
    });

  it('are read, and nonsense refused', () => {
    const f = parseMovieBrowse({ occasion: 'halloween' }, 50)!;
    expect(f.occasion).toBe('halloween');
    expect(parseMovieBrowse({ occasion: 'pascua' }, 50)).toBeNull();
    expect(movieBrowseKey(f, 'es', 'CL')).not.toBe(movieBrowseKey(parseMovieBrowse({}, 50)!, 'es', 'CL'));
  });

  it('take only the keyword called exactly so', () => {
    const raw = { results: [{ id: 1, name: 'christmas party' }, { id: 2, name: 'Christmas' }] };
    expect(keywordNamed(raw, 'christmas')).toBe(2);
    expect(keywordNamed(raw, 'santa')).toBeNull();
    expect(keywordNamed({}, 'christmas')).toBeNull();
  });

  it('discover with any of the keywords found, asked for once', async () => {
    const fetch = tmdb({ christmas: 10, 'santa claus': 12 });
    const d = deps(fetch);
    const out = await handleTmdb(get({ occasion: 'christmas', type: 'movie' }), d);
    expect(out.body).toMatchObject({ occasion: 'christmas', results: [{ title: 'Elf' }], totalPages: 3 });
    const urls = () => fetch.mock.calls.map((c) => new URL(String(c[0])));
    expect(urls().find((u) => u.pathname.endsWith('/discover/movie'))!.searchParams.get('with_keywords')).toBe('10|12');
    await handleTmdb(get({ occasion: 'christmas', type: 'tv' }), d);
    expect(urls().filter((u) => u.pathname.endsWith('/search/keyword'))).toHaveLength(OCCASION_MOVIES.christmas.length);
  });

  it('no keyword known: nothing, never everything', async () => {
    const fetch = tmdb({});
    const out = await handleTmdb(get({ occasion: 'christmas' }), deps(fetch));
    expect(out.body).toMatchObject({ occasion: 'christmas', results: [] });
    expect(fetch.mock.calls.some((c) => String(c[0]).includes('/discover/'))).toBe(false);
  });

  it('with words, keeps what has one of the keywords', async () => {
    const fetch = tmdb({ christmas: 10 }, (url) => {
      if (url.pathname.endsWith('/movie/1/keywords')) return { keywords: [{ id: 10, name: 'christmas' }] };
      if (url.pathname.endsWith('/movie/2/keywords')) return { keywords: [{ id: 77, name: 'dwarf' }] };
      if (url.pathname.endsWith('/search/movie')) return { results: [movie(1, 'Elf'), movie(2, 'Elf Wars')], total_pages: 1 };
      return null;
    });
    const out = await handleTmdb(get({ q: 'elf', occasion: 'christmas', type: 'movie' }), deps(fetch));
    expect((out.body as { results: { id: number }[] }).results.map((r) => r.id)).toEqual([1]);
  });
});
