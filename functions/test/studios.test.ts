import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import type { Fetch } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { companiesNamed, STUDIOS } from '../src/studios.js';
import { movieBrowseKey, parseMovieBrowse } from '../src/tmdb_browse.js';
import { handleTmdb, type ImdbRating, type TmdbDeps, type TmdbResponse } from '../src/tmdb_handler.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});
const movie = (id: number, title: string) => ({
  id,
  title,
  release_date: '2012-11-01',
  vote_average: 7.3,
  vote_count: 5000,
  genre_ids: [16],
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
  now: () => Date.UTC(2026, 11, 27),
});
const get = (query: Record<string, string>) => ({ method: 'GET', path: '/browse', query, ip: '1.2.3.4' });
const asked = { studios: 'animation', genre: 'animacion', type: 'movie' };

/** A TMDB that knows [known] companies, and one page of titles. */
const tmdb = (known: Record<string, number>, extra: (url: URL) => unknown = () => null) =>
  vi.fn<Fetch>(async (raw) => {
    const url = new URL(String(raw));
    if (url.pathname.endsWith('/search/company')) {
      const q = url.searchParams.get('query')!;
      return res(200, { results: [{ id: 999, name: `${q} Japan` }, ...(q in known ? [{ id: known[q], name: q }] : [])] });
    }
    return res(200, extra(url) ?? { results: [movie(1, 'Wreck-It Ralph')], total_pages: 3 });
  });
const urls = (fetch: ReturnType<typeof tmdb>) => fetch.mock.calls.map((c) => new URL(String(c[0])));

describe('the animation studios', () => {
  it('are read, and nonsense refused', () => {
    const f = parseMovieBrowse(asked, 50)!;
    expect(f.studios).toBe('animation');
    expect(parseMovieBrowse({}, 50)!.studios).toBeNull();
    expect(parseMovieBrowse({ studios: 'constructor' }, 50)).toBeNull();
    const plain = parseMovieBrowse({ genre: 'animacion', type: 'movie' }, 50)!;
    expect(movieBrowseKey(f, 'es', 'CL')).not.toBe(movieBrowseKey(plain, 'es', 'CL'));
  });

  it('take only those called exactly so, all of them', () => {
    const raw = { results: [{ id: 1, name: 'Pixar Japan' }, { id: 2, name: 'PIXAR' }, { id: 3, name: 'Pixar' }] };
    expect(companiesNamed(raw, 'Pixar')).toEqual([2, 3]);
    expect(companiesNamed({}, 'Pixar')).toEqual([]);
  });

  it('discover what any of them made, their ids asked for once', async () => {
    const fetch = tmdb({ Pixar: 30, 'Walt Disney Pictures': 20 });
    const d = deps(fetch);
    const out = await handleTmdb(get(asked), d);
    expect(out.body).toMatchObject({ results: [{ title: 'Wreck-It Ralph' }], totalPages: 3 });
    const discover = urls(fetch).find((u) => u.pathname.endsWith('/discover/movie'))!;
    expect(discover.searchParams.get('with_companies')).toBe('20|30');
    expect(discover.searchParams.get('with_genres')).toBe('16');
    await handleTmdb(get({ ...asked, sort: 'rating' }), d);
    expect(urls(fetch).filter((u) => u.pathname.endsWith('/search/company'))).toHaveLength(STUDIOS.animation.length);
  });

  it('not to be had: animated films all the same, for a little while', async () => {
    const good = tmdb({});
    const fetch = vi.fn<Fetch>(async (raw, init) =>
      String(raw).includes('/search/company') ? res(500, {}) : good(raw, init),
    );
    const out = await handleTmdb(get(asked), deps(fetch));
    expect(out.body).toMatchObject({ results: [{ title: 'Wreck-It Ralph' }] });
    expect(out.maxAge).toBeLessThan(3 * 3600);
  });

  it('with words, keeps what they made', async () => {
    const fetch = tmdb({ Pixar: 30 }, (url) => {
      if (url.pathname.endsWith('/movie/1')) return { production_companies: [{ id: 30, name: 'Pixar' }] };
      if (url.pathname.endsWith('/movie/2')) return { production_companies: [{ id: 77, name: 'Toei' }] };
      if (url.pathname.endsWith('/search/movie')) return { results: [movie(1, 'Up'), movie(2, 'Up Up')], total_pages: 1 };
      return null;
    });
    const out = await handleTmdb(get({ ...asked, q: 'up' }), deps(fetch));
    expect((out.body as { results: { id: number }[] }).results.map((r) => r.id)).toEqual([1]);
  });

  it('with words, a title that fails to answer is left out only for a little while', async () => {
    const page = (failing: boolean) =>
      vi.fn<Fetch>(async (raw) => {
        const url = new URL(String(raw));
        if (url.pathname.endsWith('/search/company')) return res(200, { results: [{ id: 30, name: url.searchParams.get('query') }] });
        if (url.pathname.endsWith('/movie/1')) return failing ? res(401, {}) : res(200, { production_companies: [{ id: 30, name: 'Pixar' }] });
        return res(200, { results: [movie(1, 'Up')], total_pages: 1 });
      });
    const failed = await handleTmdb(get({ ...asked, q: 'up' }), deps(page(true)));
    expect((failed.body as { results: unknown[] }).results).toEqual([]);
    expect(failed.maxAge).toBeLessThanOrEqual(600);
    const fine = await handleTmdb(get({ ...asked, q: 'up' }), deps(page(false)));
    expect((fine.body as { results: unknown[] }).results).toHaveLength(1);
    expect(fine.maxAge).toBe(3 * 3600);
  });
});
