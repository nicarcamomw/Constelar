import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import type { Fetch } from '../src/igdb.js';
import { Dictionary } from '../src/fuzzy.js';
import { RateLimiter } from '../src/rate_limit.js';
import { discoverParams, eraDates, fits, parseMovieBrowse, sortSearched, toStreamers } from '../src/tmdb_browse.js';
import { handleTmdb, type ImdbRating, type TmdbDeps, type TmdbResponse } from '../src/tmdb_handler.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

const NOW = Date.UTC(2026, 11, 7);
const movie = (id: number, title: string, date: string, avg: number, popularity = 1) => ({
  id,
  title,
  release_date: date,
  vote_average: avg,
  vote_count: 500,
  genre_ids: [27],
  media_type: 'movie',
  popularity,
});

function deps(fetch: Fetch): TmdbDeps {
  return {
    fetch,
    credential: () => 'v3key',
    omdbKey: () => '-',
    cache: new TtlCache<TmdbResponse>(100),
    imdbCache: new TtlCache<ImdbRating>(100),
    limiter: new RateLimiter(100, 100),
    now: () => NOW,
    knownTitles: () => new Dictionary(async () => []),
  };
}
const get = (path: string, query: Record<string, string> = {}) => ({ method: 'GET', path, query, ip: '1.2.3.4' });

describe('Sunny filters', () => {
  it('reads the filters and refuses nonsense', () => {
    expect(parseMovieBrowse({ era: '2010s', min: '7', provider: '8', sort: 'rating' }, 50)).toMatchObject({
      q: '',
      type: 'all',
      era: '2010s',
      min: 7,
      provider: [8],
      sort: 'rating',
      page: 1,
    });
    expect(parseMovieBrowse({ q: 'dune' }, 50)?.sort).toBe('relevance');
    expect(parseMovieBrowse({}, 50)?.sort).toBe('popular');
    expect(parseMovieBrowse({ era: '1970s' }, 50)).toBeNull();
    expect(parseMovieBrowse({ genre: 'nope' }, 50)).toBeNull();
    expect(parseMovieBrowse({ min: '11' }, 50)).toBeNull();
    expect(parseMovieBrowse({ provider: 'netflix' }, 50)).toBeNull();
    // Several services: any of them, each once, in order.
    expect(parseMovieBrowse({ provider: '119|8|8' }, 50)?.provider).toEqual([8, 119]);
    expect(parseMovieBrowse({ provider: '8|x' }, 50)).toBeNull();
    expect(discoverParams(parseMovieBrowse({ provider: '119|8' }, 50)!, 'movie', 'CL', new Date(NOW)).with_watch_providers).toBe('8|119');
    expect(parseMovieBrowse({ page: '99' }, 50)).toBeNull();
  });

  it('turns them into discover parameters for each kind', () => {
    const f = parseMovieBrowse({ genre: 'terror', era: '2010s', min: '7', provider: '8', sort: 'rating' }, 50)!;
    const m = discoverParams(f, 'movie', 'CL', new Date(NOW));
    expect(m).toMatchObject({
      with_genres: '27',
      'primary_release_date.gte': '2010-01-01',
      'primary_release_date.lte': '2019-12-31',
      sort_by: 'vote_average.desc',
      'vote_count.gte': '300',
      'vote_average.gte': '7',
      with_watch_providers: '8',
      watch_region: 'CL',
    });
    const tv = discoverParams(f, 'tv', 'CL', new Date(NOW));
    expect(tv['first_air_date.gte']).toBe('2010-01-01');
    expect(tv['vote_count.gte']).toBe('150');
  });

  it('newest stops today; upcoming starts tomorrow, the most awaited first', () => {
    const newest = discoverParams(parseMovieBrowse({ sort: 'newest' }, 50)!, 'movie', 'CL', new Date(NOW));
    expect(newest).toMatchObject({ sort_by: 'primary_release_date.desc', 'primary_release_date.lte': '2026-12-07' });
    const up = discoverParams(parseMovieBrowse({ era: 'upcoming' }, 50)!, 'movie', 'CL', new Date(NOW));
    expect(up).toMatchObject({ sort_by: 'popularity.desc', 'primary_release_date.gte': '2026-12-08' });
    expect(up).not.toHaveProperty('vote_count.gte');
    expect(eraDates('classic', new Date(NOW))).toEqual({ from: null, to: '1989-12-31' });
  });

  it('a searched title fits by genre, rating and year', () => {
    const f = parseMovieBrowse({ q: 'it', genre: 'terror', era: '2010s', min: '7' }, 50)!;
    const base = { id: 1, kind: 'movie' as const, title: 'It', originalTitle: null, poster: null, backdrop: null, summary: null, releaseDate: null };
    expect(fits({ ...base, year: 2017, rating: 73, genres: ['terror'] }, f, new Date(NOW))).toBe(true);
    expect(fits({ ...base, year: 1990, rating: 73, genres: ['terror'] }, f, new Date(NOW))).toBe(false);
    expect(fits({ ...base, year: 2017, rating: 65, genres: ['terror'] }, f, new Date(NOW))).toBe(false);
    expect(fits({ ...base, year: 2017, rating: 73, genres: ['comedia'] }, f, new Date(NOW))).toBe(false);
  });

  it('still to come, and the newest, go by the day and not only the year', () => {
    const f = parseMovieBrowse({ q: 'dune', era: 'upcoming' }, 50)!;
    const on = (id: number, releaseDate: string | null) => ({
      id,
      kind: 'movie' as const,
      title: 'Dune',
      originalTitle: null,
      poster: null,
      backdrop: null,
      summary: null,
      rating: null,
      genres: [],
      releaseDate,
      year: releaseDate ? Number(releaseDate.slice(0, 4)) : null,
    });
    // Today is 2026-12-07.
    expect(fits(on(1, '2026-03-01'), f, new Date(NOW))).toBe(false);
    expect(fits(on(2, '2026-12-07'), f, new Date(NOW))).toBe(false);
    expect(fits(on(3, '2026-12-18'), f, new Date(NOW))).toBe(true);
    expect(fits(on(4, null), f, new Date(NOW))).toBe(true);
    const rows = [on(1, '2026-03-01'), on(4, null), on(3, '2026-12-18'), on(5, '2024-02-27')];
    expect(sortSearched(rows, 'newest', new Map()).map((m) => m.id)).toEqual([3, 1, 5, 4]);
  });

  it('lists the services in the country, the biggest first', () => {
    const out = toStreamers(
      {
        results: [
          { provider_id: 337, provider_name: 'Disney Plus', logo_path: '/d.jpg', display_priorities: { CL: 3 } },
          { provider_id: 8, provider_name: 'Netflix', logo_path: '/n.jpg', display_priorities: { CL: 1, US: 2 } },
          { provider_id: 9, provider_name: 'Only US', display_priorities: { US: 1 } },
        ],
      },
      'CL',
    );
    expect(out).toEqual([
      { id: 8, name: 'Netflix', logo: '/n.jpg' },
      { id: 337, name: 'Disney Plus', logo: '/d.jpg' },
    ]);
  });

  it('with words: searches two pages, leaves out what does not fit, orders it', async () => {
    const fetch = vi.fn<Fetch>(async (url) => {
      const u = String(url);
      if (u.includes('page=2')) return res(200, { results: [movie(3, 'It Follows', '2014-03-13', 6.8, 50)], total_pages: 9 });
      return res(200, {
        results: [movie(1, 'It', '2017-09-06', 7.2, 40), movie(2, 'It (1990)', '1990-11-18', 6.8, 9), movie(4, 'It Chapter Two', '2019-09-04', 7.4, 30)],
        total_pages: 9,
      });
    });
    const out = await handleTmdb(get('/browse', { q: 'it', type: 'movie', era: '2010s', min: '7', sort: 'rating' }), deps(fetch));
    expect(fetch).toHaveBeenCalledTimes(2);
    const body = out.body as { results: { title: string }[]; page: number; totalPages: number };
    expect(body.results.map((r) => r.title)).toEqual(['It Chapter Two', 'It']);
    expect(body).toMatchObject({ page: 1, totalPages: 5 });
    // Filtered here: how many there are in all isn't known.
    expect(body).not.toHaveProperty('total');
  });

  it('with words and a service: only what streams there', async () => {
    const fetch = vi.fn<Fetch>(async (url) => {
      const u = String(url);
      if (u.includes('/watch/providers/movie')) {
        return res(200, { results: [{ provider_id: 8, provider_name: 'Netflix', display_priorities: { CL: 1 } }] });
      }
      if (u.includes('/movie/1/watch/providers')) {
        return res(200, { results: { CL: { flatrate: [{ provider_name: 'Netflix', provider_id: 8 }] } } });
      }
      if (u.includes('/watch/providers')) return res(200, { results: {} });
      return res(200, { results: [movie(1, 'It', '2017-09-06', 7.2), movie(4, 'It Chapter Two', '2019-09-04', 7.4)], total_pages: 1 });
    });
    const out = await handleTmdb(get('/browse', { q: 'it', type: 'movie', provider: '8', region: 'CL' }), deps(fetch));
    expect((out.body as { results: { title: string }[] }).results.map((r) => r.title)).toEqual(['It']);
  });

  it('with words and several services: what streams on any of them', async () => {
    const fetch = vi.fn<Fetch>(async (url) => {
      const u = String(url);
      if (u.includes('/watch/providers/movie')) {
        return res(200, {
          results: [
            { provider_id: 8, provider_name: 'Netflix', display_priorities: { CL: 1 } },
            { provider_id: 119, provider_name: 'Prime Video', display_priorities: { CL: 2 } },
          ],
        });
      }
      if (u.includes('/movie/1/watch/providers')) {
        return res(200, { results: { CL: { flatrate: [{ provider_name: 'Netflix', provider_id: 8 }] } } });
      }
      if (u.includes('/movie/4/watch/providers')) {
        return res(200, { results: { CL: { flatrate: [{ provider_name: 'Prime Video', provider_id: 119 }] } } });
      }
      if (u.includes('/watch/providers')) return res(200, { results: {} });
      return res(200, {
        results: [movie(1, 'It', '2017-09-06', 7.2), movie(4, 'It Chapter Two', '2019-09-04', 7.4), movie(5, 'It Follows', '2014-05-03', 6.6)],
        total_pages: 1,
      });
    });
    const out = await handleTmdb(get('/browse', { q: 'it', type: 'movie', provider: '8|119', region: 'CL' }), deps(fetch));
    expect((out.body as { results: { title: string }[] }).results.map((r) => r.title).sort()).toEqual(['It', 'It Chapter Two']);
  });

  it('without words: discover for both kinds, in turn', async () => {
    const fetch = vi.fn<Fetch>(async (url) =>
      res(200, {
        results: String(url).includes('/discover/tv')
          ? [{ id: 9, name: 'Dark', first_air_date: '2017-12-01', vote_average: 8.4, vote_count: 900, genre_ids: [18] }]
          : [movie(1, 'It', '2017-09-06', 7.2)],
        total_pages: 4,
        total_results: String(url).includes('/discover/tv') ? 30 : 70,
      }),
    );
    const out = await handleTmdb(get('/browse', { era: '2010s', provider: '8' }), deps(fetch));
    const urls = fetch.mock.calls.map((c) => String(c[0]));
    expect(urls.some((u) => u.includes('/discover/movie') && u.includes('with_watch_providers=8'))).toBe(true);
    expect(urls.some((u) => u.includes('/discover/tv') && u.includes('first_air_date.gte=2010-01-01'))).toBe(true);
    expect(out.body).toMatchObject({ results: [{ title: 'It' }, { title: 'Dark' }], page: 1, totalPages: 4, total: 100 });
  });

  it('/streamers answers the country list', async () => {
    const fetch = vi.fn<Fetch>(async () =>
      res(200, { results: [{ provider_id: 8, provider_name: 'Netflix', logo_path: '/n.jpg', display_priorities: { MX: 1 } }] }),
    );
    const out = await handleTmdb(get('/streamers', { region: 'MX' }), deps(fetch));
    expect(String(fetch.mock.calls[0]![0])).toContain('watch_region=MX');
    expect(out.body).toEqual({ providers: [{ id: 8, name: 'Netflix', logo: '/n.jpg' }] });
  });
});
