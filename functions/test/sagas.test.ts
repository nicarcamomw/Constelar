import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import type { Fetch } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { isSaga, pickByName, sagaMovies, sagaName, SAGAS, sagasOf } from '../src/sagas.js';
import { handleTmdb, type TmdbDeps } from '../src/tmdb_handler.js';

const movie = (id: number, title: string, release_date: string, extra: Record<string, unknown> = {}) => ({
  id, title, original_title: title, release_date, poster_path: '/p.jpg', vote_count: 9000, vote_average: 7, ...extra,
});
const names = (raw: Record<string, unknown>, lang = 'es-MX') => sagasOf(raw, lang).map((s) => s.name);
const inside = (id: number, name: string) => ({ belongs_to_collection: { id, name } });

describe('the sagas of a movie', () => {
  it('each Spider-Man is of his own', () => {
    expect(names(movie(558, 'Spider-Man 2', '2004-06-25', inside(556, 'Spider-Man - Colección')))).toEqual(['Spider-Man de Tobey Maguire']);
    expect(names(movie(1930, 'The Amazing Spider-Man', '2012-06-23', inside(125574, 'x')))).toEqual(['Spider-Man de Andrew Garfield']);
    expect(names(movie(315635, 'Spider-Man: Homecoming', '2017-07-05', inside(531241, 'x')))).toEqual([
      'Spider-Man de Tom Holland',
      'Saga del Infinito · Marvel',
    ]);
    expect(names(movie(634649, 'Spider-Man: No Way Home', '2021-12-15', inside(531241, 'x')), 'en-US')).toEqual([
      "Tom Holland's Spider-Man",
      'The Multiverse Saga · Marvel',
    ]);
  });

  it('what TMDB mixes is told apart: X-Men, Star Wars, Superman, Batman', () => {
    expect(names(movie(36658, 'X2', '2003-04-24', inside(748, 'X-Men - Colección')))).toEqual(['X-Men: la trilogía original', 'Universo X-Men']);
    expect(names(movie(263115, 'Logan', '2017-02-28', inside(453993, 'Wolverine - Colección')))).toEqual(['Saga Wolverine', 'Universo X-Men']);
    expect(names(movie(1893, 'Star Wars: Episode I - The Phantom Menace', '1999-05-19', inside(10, 'Star Wars - Colección')))).toEqual([
      'Star Wars: las precuelas',
      'Todo Star Wars',
    ]);
    expect(names(movie(1924, 'Superman', '1978-12-14', inside(1, 'x')))).toEqual(['Superman de Christopher Reeve']);
    expect(names(movie(49521, 'Man of Steel', '2013-06-12'))).toEqual(['Superman de Henry Cavill', 'Universo DC (2013 a 2023)']);
    expect(names(movie(1061474, 'Superman', '2025-07-09', inside(1540907, 'x')))).toEqual(['Superman de David Corenswet', 'Nuevo Universo DC']);
    // One of ours known only by its name.
    expect(names(movie(3, 'Batman: Hush', '2019-07-19'))).toEqual(['DC animado (2013 a 2020)']);
    expect(names(movie(155, 'The Dark Knight', '2008-07-16', inside(263, 'x')))).toEqual(['Batman de Christian Bale']);
    // By who plays him, and the whole after.
    expect(names(movie(37724, 'Skyfall', '2012-10-24', inside(645, 'James Bond - Colección')))).toEqual(['007 de Daniel Craig', 'Saga James Bond']);
  });

  it('any other is TMDB\'s collection; none, none', () => {
    expect(sagasOf(movie(1, 'Back to the Future', '1985-07-03', inside(264, 'Volver al futuro - Colección')), 'es-MX')).toEqual([
      { id: '264', name: 'Saga Volver al futuro' },
    ]);
    expect(names(movie(1, 'x', '1985-07-03', inside(264, 'Back to the Future Collection')), 'en-US')).toEqual(['Back to the Future saga']);
    expect(names(movie(1, 'Dune', '1984-12-14'))).toEqual([]);
    // A number of ours that TMDB gives to another movie, and one of ours
    // under another number.
    expect(names(movie(1726, 'Something Else', '2008-04-30'))).toEqual([]);
    expect(names(movie(99, 'Iron Man', '2008-04-30'))).toEqual(['Saga del Infinito · Marvel']);
    expect(names(movie(99, 'Iron Man', '2008-04-30', { vote_count: 3 }))).toEqual([]);
  });

  it("a collection's name, without the word", () => {
    for (const [raw, name] of [
      ['Star Wars - Colección', 'Star Wars'],
      ['Star Wars Collection', 'Star Wars'],
      ['Harry Potter (Colección)', 'Harry Potter'],
      ['Colección Rocky', 'Rocky'],
      ['Saga Crepúsculo', 'Crepúsculo'],
      ['La saga de los Hatfield', 'La saga de los Hatfield'],
      ['スター・ウォーズ シリーズ', 'スター・ウォーズ'],
      ['ハリー・ポッター（シリーズ）', 'ハリー・ポッター'],
      ['The Collection', 'The Collection'],
      ['Collection', 'Collection'],
    ] as const) {
      expect(sagaName(raw)).toBe(name);
    }
  });

  it('ours are well told: no key twice, no movie twice, phases in order', () => {
    expect(new Set(SAGAS.map((s) => s.key)).size).toBe(SAGAS.length);
    const byNumber = new Map<number, string>();
    for (const s of SAGAS) {
      expect(isSaga(s.key)).toBe(true);
      expect(s.key).not.toMatch(/^\d+$/);
      const ids = s.movies.map((m) => m[0]).filter((id) => id > 0);
      expect(new Set(ids).size, s.key).toBe(ids.length);
      // One number, one movie, in every saga it's in.
      for (const [id, title, year] of s.movies) {
        if (id === 0) continue;
        expect(byNumber.get(id) ?? `${title}${year}`).toBe(`${title}${year}`);
        byNumber.set(id, `${title}${year}`);
      }
      const phases = s.movies.map((m) => m[3] ?? 0);
      expect(phases).toEqual([...phases].sort((a, b) => a - b));
    }
    expect(SAGAS.find((s) => s.key === 'marvel-infinito')!.movies).toHaveLength(23);
  });
});

describe('a saga\'s movies', () => {
  const res = (body: unknown, status = 200) => ({ status, ok: status < 300, json: async () => body, text: async () => JSON.stringify(body) });
  const deps = (fetch: Fetch): TmdbDeps => ({
    fetch, credential: () => 'k', omdbKey: () => '-', cache: new TtlCache(10), imdbCache: new TtlCache(10), limiter: new RateLimiter(100, 100),
  });
  const get = (id: string) => ({ method: 'GET', path: '/saga', query: { id, lang: 'es' }, ip: '1' });

  it("a collection's, as they came out, asked once", async () => {
    const fetch = vi.fn<Fetch>(async () =>
      res({
        parts: [
          movie(559, 'Spider-Man 3', '2007-05-01'),
          movie(1, 'Una sin fecha', ''),
          movie(557, 'Spider-Man', '2002-05-01'),
          movie(2, 'Solo un nombre', '', { poster_path: null }),
          movie(558, 'Spider-Man 2', '2004-06-25'),
        ],
      }),
    );
    const d = deps(fetch);
    const out = await handleTmdb(get('556'), d);
    expect(fetch.mock.calls[0]![0]).toContain('/collection/556?language=es-MX');
    expect((out.body as { results: { id: number }[] }).results.map((r) => r.id)).toEqual([557, 558, 559, 1]);
    await handleTmdb(get('556'), d);
    expect(fetch).toHaveBeenCalledTimes(1);
    for (const bad of ['', 'x', '0', '../movie/1', 'marvel']) expect((await handleTmdb(get(bad), d)).status).toBe(400);
  });

  it('ours, checked against TMDB: a wrong number is looked up by name', async () => {
    const saga = SAGAS.find((s) => s.key === 'marvel-infinito')!;
    const ask = async (path: string, params: Record<string, string>): Promise<Record<string, unknown>> => {
      if (path === '/search/movie') {
        return params.query === 'Thor'
          ? { results: [movie(5, 'Almighty Thor', '2011-05-07'), movie(7, 'Thor', '2011-04-21'), movie(6, 'Thor', '2011-01-01', { vote_count: 1 })] }
          : { results: [] };
      }
      const id = Number(path.split('/').pop());
      const e = saga.movies.find((m) => m[0] === id)!;
      // Thor's number brings a stranger; Hulk's, nothing at all.
      if (e[1] === 'Thor') return movie(id, 'A Stranger', '1960-01-01');
      if (e[1] === 'The Incredible Hulk') return {};
      return movie(id, e[1], `${e[2]}-01-01`);
    };
    const { results, whole } = await sagaMovies('marvel-infinito', ask);
    expect(whole).toBe(true);
    expect(results).toHaveLength(22);
    expect(results.find((r) => r.title === 'Thor')).toMatchObject({ id: 7, phase: 1 });
    expect(results.some((r) => r.title === 'A Stranger' || r.title === 'The Incredible Hulk')).toBe(false);
    expect(results.at(-1)!.phase).toBe(3);
  });

  it('one TMDB fails to bring is left out for now; all of them, a failure', async () => {
    const some = await sagaMovies('superman-reeve', async (path) => {
      if (path === '/movie/8536') throw new Error('tmdb 500');
      const e = SAGAS.find((s) => s.key === 'superman-reeve')!.movies.find((m) => path === `/movie/${m[0]}`)!;
      return movie(e[0], e[1], `${e[2]}-06-01`);
    });
    expect(some.whole).toBe(false);
    expect(some.results).toHaveLength(3);
    await expect(sagaMovies('superman-reeve', async () => { throw new Error('tmdb 500'); })).rejects.toThrow('500');
  });

  it('by its name: the very name and year, the most voted', () => {
    expect(pickByName([movie(1, 'Superman', '1978-01-01')], [0, 'Superman', 2025])).toBeNull();
    expect(pickByName(undefined, [0, 'Superman', 2025])).toBeNull();
  });
});
