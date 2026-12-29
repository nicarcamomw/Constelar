import { afterEach, describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import { correct, Dictionary, distance, fitOf, found, keyPhrase, type Known, likeness, matches, sound, words } from '../src/fuzzy.js';
import { handleIgdb, type IgdbResponse, resetBrowseMemory } from '../src/handler.js';
import { type Fetch, TwitchToken } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { handleTmdb, type ImdbRating, resetTmdbMemory, type TmdbResponse } from '../src/tmdb_handler.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

const known: Known[] = [
  { title: 'Hollow Knight', votes: 9000 },
  { title: 'Hollow Knight: Silksong', votes: 3000 },
  { title: 'Hollow Man', votes: 2000 },
  { title: 'The Legend of Zelda: Breath of the Wild', votes: 12000 },
  { title: 'Elden Ring', votes: 11000 },
  { title: 'God of War', votes: 10000 },
  { title: 'Halo Infinite', votes: 5000 },
  { title: 'Halo 3', votes: 7000 },
  { title: 'Minecraft', votes: 9000 },
  { title: 'Celeste', votes: 6000 },
  { title: 'Interestelar', original: 'Interstellar', votes: 30000 },
  { title: 'Spider-Man', votes: 8000 },
  { title: 'Final Fantasy VII', votes: 9000 },
  { title: 'Breaking Bad', votes: 15000 },
  { title: 'El señor de los anillos: La comunidad del anillo', original: 'The Lord of the Rings: The Fellowship of the Ring', votes: 25000 },
  { title: 'Resident Evil 4', votes: 8000 },
  { title: 'Resident Evil 2', votes: 8000 },
];

describe('likeness', () => {
  it('counts letters changed, added, dropped and swapped', () => {
    expect(distance('hollow', 'holow')).toBe(1);
    expect(distance('breath', 'braeth')).toBe(1);
    expect(distance('ring', 'ring')).toBe(0);
  });

  it('hears words as they sound', () => {
    expect(sound('knight')).toBe(sound('nite'));
    expect(sound('hollow')).toBe(sound('holow'));
    expect(sound('vida')).toBe(sound('bida'));
  });

  it('reads numbers as numbers', () => {
    expect(words('Final Fantasy VII')).toEqual(['final', 'fantasy', '7']);
    expect(words('Pokémon & Friends')).toEqual(['pokemon', 'and', 'friends']);
  });

  it('forgives typos, missing words, the word still being typed, and spaces', () => {
    expect(likeness('holow nite', 'Hollow Knight')).toBeGreaterThan(0.9);
    expect(likeness('zelda breth', 'The Legend of Zelda: Breath of the Wild')).toBeGreaterThan(0.8);
    expect(likeness('hollow kni', 'Hollow Knight')).toBe(1);
    // A word every object answers to ("Bridge Constructor Portal").
    expect(likeness('constructor', 'Bridge Constructor Portal')).toBeGreaterThan(0.8);
    expect(likeness('valueof', 'toString')).toBeLessThan(0.5);
    // A letter short, among words that are right.
    expect(likeness('mad ma furia', 'Mad Max: Furia en el camino')).toBeGreaterThan(0.78);
    expect(likeness('it follows', 'At Follows')).toBeLessThan(0.78);
    // "ll" and "y" sound alike in Spanish, and "d" is "de" in a hurry.
    expect(likeness('señor d los aniyos', 'El señor de los anillos')).toBeGreaterThan(0.9);
    expect(likeness('la yamada', 'La llamada')).toBeGreaterThan(0.9);
    expect(likeness('spiderman', 'Spider-Man')).toBe(1);
  });

  it('never trades one number for another', () => {
    expect(likeness('resident evil 3', 'Resident Evil 4')).toBeLessThanOrEqual(0.5);
    expect(likeness('halo 2', 'Halo 3')).toBeLessThanOrEqual(0.5);
  });
});

describe('correct', () => {
  const fix = (q: string) => correct(q, known)?.title ?? null;

  it('finds what was meant', () => {
    expect(fix('holow nite')).toBe('Hollow Knight');
    expect(fix('zelda breth')).toBe('The Legend of Zelda: Breath of the Wild');
    expect(fix('eldn ring')).toBe('Elden Ring');
    expect(fix('god of wor')).toBe('God of War');
    expect(fix('halo infinte')).toBe('Halo Infinite');
    expect(fix('silsong')).toBe('Hollow Knight: Silksong');
    expect(fix('breking bad')).toBe('Breaking Bad');
    expect(fix('final fantasy 7')).toBe('Final Fantasy VII');
  });

  it('in either language a title has', () => {
    expect(fix('intersteler')).toBe('Interstellar');
    expect(fix('senor de los anillos')).toBe('El señor de los anillos: La comunidad del anillo');
    expect(fix('lord of the rigns')).toBe('The Lord of the Rings: The Fellowship of the Ring');
  });

  it('leaves alone what is right, unknown, too short or a different number', () => {
    expect(fix('Celeste')).toBeNull();
    expect(fix('Interestelar')).toBeNull();
    expect(fix('asdfgh')).toBeNull();
    expect(fix('ab')).toBeNull();
    expect(fix('the')).toBeNull();
    expect(fix('resident evil 3')).toBeNull();
    expect(fix('hollow mask')).not.toBe('Hollow Man');
  });

  it('knows when a search already found it', () => {
    expect(found('hollow', ['Hollow Knight'])).toBe(true);
    expect(found('holow nite', ['Hollow Mask', null])).toBe(false);
  });
});

describe('relevance', () => {
  const guardians: Known[] = [
    { title: 'Guardianes de la Galaxia', original: 'Guardians of the Galaxy', votes: 28000 },
    { title: 'Guardianes de la Galaxia Vol. 2', original: 'Guardians of the Galaxy Vol. 2', votes: 21000 },
    { title: 'El origen de los guardianes', original: 'Rise of the Guardians', votes: 6000 },
    { title: 'Interestelar', original: 'Interstellar', votes: 36000 },
    { title: 'Los juegos del hambre', original: 'The Hunger Games', votes: 22000 },
  ];
  const find = (q: string) => matches(q, guardians, 10).map((m) => m.known.title);

  it('finds a title from its beginning, articles and typos aside', () => {
    expect(find('los guardianes de')[0]).toBe('Guardianes de la Galaxia');
    expect(find('gardianes de la galaxia')[0]).toBe('Guardianes de la Galaxia');
    expect(find('los guardiane')[0]).toBe('Guardianes de la Galaxia');
    expect(find('guardianes galaxia 2')).toEqual(['Guardianes de la Galaxia Vol. 2']);
    expect(find('intrest')).toEqual(['Interestelar']);
    expect(find('juegos del')).toEqual(['Los juegos del hambre']);
    expect(find('asdfgh')).toEqual([]);
  });

  it('the title itself fits best, then its beginning, then its words', () => {
    expect(fitOf('dune', ['Dune'])).toBe(2);
    expect(fitOf('the batman', ['Batman'])).toBe(2);
    expect(fitOf('spiderman', ['Spider-Man'])).toBe(2);
    expect(fitOf('los guardianes de', ['Guardianes de la Galaxia'])).toBe(1);
    expect(fitOf('galaxia guardianes', ['Guardianes de la Galaxia'])).toBe(0.5);
    expect(fitOf('gardianes de la galaxia', ['Guardianes de la Galaxia'])).toBeLessThan(0);
    expect(fitOf('resident evil 3', ['Resident Evil 4'])).toBeNull();
    expect(fitOf('dune', ['Interestelar', null])).toBeNull();
  });

  it('the words that say little are left out of a second search', () => {
    expect(keyPhrase('los guardianes de')).toBe('guardianes');
    expect(keyPhrase('el señor de los')).toBe('señor');
    expect(keyPhrase('dune')).toBeNull();
    expect(keyPhrase('the it')).toBeNull();
  });
});

describe('Dictionary', () => {
  it('is built once, shared, and waited for only so long', async () => {
    let builds = 0;
    let finish!: (k: Known[]) => void;
    const d = new Dictionary(
      () => {
        builds++;
        return new Promise<Known[]>((done) => (finish = done));
      },
      1000,
      () => 0,
    );
    expect(await d.get(5)).toBeNull();
    const next = d.get(1000);
    finish(known);
    expect(await next).toBe(known);
    expect(await d.get(5)).toBe(known);
    expect(builds).toBe(1);
  });

  it('keeps the old list when a rebuild fails', async () => {
    let t = 0;
    let fail = false;
    const d = new Dictionary(async () => (fail ? Promise.reject(new Error('down')) : known), 10, () => t);
    expect(await d.get(100)).toBe(known);
    t = 20;
    fail = true;
    expect(await d.get(100)).toBe(known);
  });
});

describe('searches that forgive', () => {
  afterEach(() => {
    resetBrowseMemory();
    resetTmdbMemory();
  });

  describe('Tsuki (IGDB)', () => {
    const hollow = { id: 14593, name: 'Hollow Knight', game_type: 0 };
    function deps(byQuery: Record<string, unknown[]>, dictionary: Known[] | null = known) {
      const asked: string[] = [];
      const fetch = vi.fn<Fetch>(async (url, init) => {
        if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
        const q = /search "([^"]*)"/.exec(init?.body ?? '')?.[1] ?? '';
        asked.push(q);
        return res(200, byQuery[q] ?? []);
      });
      return {
        asked,
        fetch,
        token: new TwitchToken(fetch, () => 'id', () => 'secret'),
        clientId: () => 'id',
        cache: new TtlCache<IgdbResponse>(100),
        limiter: new RateLimiter(100, 100),
        knownGames: { get: async () => dictionary } as unknown as Dictionary,
      };
    }
    const body = (out: IgdbResponse) => out.body as { results: { name: string }[]; corrected?: string; next?: number | null };

    it('Buscar corrects a typo, and says to what', async () => {
      const d = deps({ 'holow nite': [{ id: 1, name: 'Hollow Mask' }], 'hollow knight': [hollow] });
      const out = await handleIgdb({ method: 'GET', path: '/browse', query: { q: 'holow nite' }, ip: '1' }, d);
      expect(body(out).corrected).toBe('Hollow Knight');
      expect(body(out).results.map((g) => g.name)).toEqual(['Hollow Knight', 'Hollow Mask']);
      expect(body(out).next).toBeNull();
    });

    it('a title or a keyword may be any word, "constructor" too', async () => {
      const bridge = { id: 77, name: 'Bridge Constructor Portal', game_type: 0, keywords: [{ name: 'constructor' }], genres: [{ name: 'Puzzle' }] };
      for (const path of ['/search', '/browse']) {
        const out = await handleIgdb({ method: 'GET', path, query: { q: 'portal' }, ip: '1' }, deps({ portal: [bridge] }));
        expect(out.status).toBe(200);
        expect(body(out).results).toMatchObject([{ name: 'Bridge Constructor Portal', genres: ['Puzzle'] }]);
      }
    });

    it('a port of the era asked for stays when its original is of another', async () => {
      const port = { id: 9, name: 'Twilight Princess HD', game_type: 11, parent_game: 5, first_release_date: 1457049600 };
      const original = { id: 5, name: 'Twilight Princess', game_type: 0, first_release_date: 1163894400 };
      const d = deps({ twilight: [port] });
      const plain = d.fetch.getMockImplementation()!;
      // As IGDB does: by id, and of that era if one is asked for.
      d.fetch.mockImplementation(async (url, init) => {
        const at = init?.body ?? '';
        if (!at.includes('where id = (5)')) return plain(url, init);
        return res(200, at.includes('first_release_date >=') ? [] : [original]);
      });
      const names = async (query: Record<string, string>) =>
        body(await handleIgdb({ method: 'GET', path: '/browse', query: { q: 'twilight', ...query }, ip: '1' }, d)).results.map((g) => g.name);
      expect(await names({ era: '2010s' })).toEqual(['Twilight Princess HD']);
      expect(await names({})).toEqual(['Twilight Princess']);
    });

    it('leaves alone a search that found it, and asks nothing more', async () => {
      const d = deps({ 'hollow knight': [hollow] });
      const out = await handleIgdb({ method: 'GET', path: '/browse', query: { q: 'hollow knight' }, ip: '1' }, d);
      expect(body(out).corrected).toBeUndefined();
      expect(d.asked).toEqual(['hollow knight']);
    });

    it('without the dictionary yet, answers as typed and only briefly', async () => {
      const d = deps({}, null);
      const out = await handleIgdb({ method: 'GET', path: '/browse', query: { q: 'holow nite' }, ip: '1' }, d);
      expect(body(out).corrected).toBeUndefined();
      expect(out.maxAge).toBe(5);
      // The app is told: it doesn't keep it for hours.
      expect((out.body as { soon?: boolean }).soon).toBe(true);
    });

    it('/warm builds the dictionary ahead, for the despertador', async () => {
      const d = deps({});
      const out = await handleIgdb({ method: 'GET', path: '/warm', query: {}, ip: '1' }, d);
      expect(out.status).toBe(200);
      expect(out.body).toEqual({ known: known.length });
      expect(out.maxAge).toBe(0);
    });

    it('half a title brings the famous game IGDB misses, first', async () => {
      const unknown = { id: 1, name: 'Hollow Kni', game_type: 0 };
      const d = deps({ 'hollow kn': [unknown] }, [{ title: 'Hollow Knight', votes: 9000, id: 14593 } as Known]);
      const fetch = vi.fn<Fetch>(async (url, init) =>
        (init?.body ?? '').includes('id = (14593)')
          ? res(200, [{ ...hollow, total_rating_count: 9000 }])
          : d.fetch(url, init),
      );
      const token = new TwitchToken(fetch, () => 'id', () => 'secret');
      for (const path of ['/search', '/browse']) {
        const out = await handleIgdb({ method: 'GET', path, query: { q: 'hollow kn' }, ip: '1' }, { ...d, fetch, token });
        expect(body(out).results.map((g) => g.name)).toEqual(['Hollow Knight', 'Hollow Kni']);
        expect(body(out).corrected).toBeUndefined();
      }
    });

    it('nothing found, nor known: the names that hold the words', async () => {
      const d = deps({}, []);
      const fetch = vi.fn<Fetch>(async (url, init) =>
        (init?.body ?? '').includes('name ~ *"rare gam"*') ? res(200, [{ id: 7, name: 'A Rare Game' }]) : d.fetch(url, init),
      );
      const token = new TwitchToken(fetch, () => 'id', () => 'secret');
      const out = await handleIgdb({ method: 'GET', path: '/browse', query: { q: 'rare gam' }, ip: '1' }, { ...d, fetch, token });
      expect(body(out).results.map((g) => g.name)).toEqual(['A Rare Game']);
    });

    it('the plain search corrects too', async () => {
      const d = deps({ 'hollow knight': [hollow] });
      const out = await handleIgdb({ method: 'GET', path: '/search', query: { q: 'holow nite' }, ip: '1' }, d);
      expect(body(out).corrected).toBe('Hollow Knight');
      expect(body(out).results.map((g) => g.name)).toEqual(['Hollow Knight']);
    });
  });

  describe('Sunny (TMDB)', () => {
    const interstellar = {
      id: 157336,
      media_type: 'movie',
      title: 'Interestelar',
      original_title: 'Interstellar',
      release_date: '2014-11-05',
    };
    function deps(byQuery: Record<string, unknown[]>) {
      const asked: string[] = [];
      const fetch = vi.fn<Fetch>(async (url) => {
        const u = new URL(url);
        const q = u.searchParams.get('query');
        if (q !== null) asked.push(q);
        // TMDB doesn't mind the case.
        const hit = q === null ? undefined : Object.entries(byQuery).find(([k]) => k.toLowerCase() === q.toLowerCase());
        return res(200, { results: hit?.[1] ?? [], total_pages: 1 });
      });
      return {
        asked,
        fetch,
        credential: () => 'v3key',
        omdbKey: () => '',
        cache: new TtlCache<TmdbResponse>(100),
        imdbCache: new TtlCache<ImdbRating>(100),
        limiter: new RateLimiter(100, 100),
        knownTitles: () => ({ get: async () => known }) as unknown as Dictionary,
      };
    }
    const body = (out: TmdbResponse) =>
      out.body as { results: { title: string }[]; corrected?: string; totalPages: number };

    it('/warm builds the dictionary once, from the most voted', async () => {
      const asked: string[] = [];
      const fetch = vi.fn<Fetch>(async (url) => {
        const u = new URL(url);
        asked.push(u.pathname);
        const page = u.searchParams.get('page');
        const movie = u.pathname.endsWith('/movie');
        return res(200, {
          results: [movie ? { id: Number(page), title: `Movie ${page}`, vote_count: 10 } : { id: Number(page), name: `Show ${page}`, vote_count: 5 }],
        });
      });
      const d = {
        ...deps({}),
        fetch,
        knownTitles: undefined,
      };
      const warm = () => handleTmdb({ method: 'GET', path: '/warm', query: { lang: 'es' }, ip: '1' }, d);
      expect((await warm()).body).toEqual({ known: 120 });
      // The most voted, and those most looked up now (each title once).
      expect(asked.filter((p) => p.endsWith('/discover/movie'))).toHaveLength(85);
      expect(asked.filter((p) => p.endsWith('/discover/tv'))).toHaveLength(45);
      // Built: the next one asks TMDB nothing.
      expect((await warm()).body).toEqual({ known: 120 });
      expect(asked).toHaveLength(130);
    });

    it('the search corrects a typo in either language', async () => {
      const d = deps({ Interstellar: [interstellar] });
      const out = await handleTmdb({ method: 'GET', path: '/search', query: { q: 'intersteler' }, ip: '1' }, d);
      expect(body(out).corrected).toBe('Interstellar');
      expect(body(out).results.map((m) => m.title)).toEqual(['Interestelar']);
      expect(body(out).totalPages).toBe(1);
    });

    it('Buscar with filters corrects too, keeping them', async () => {
      const d = deps({ Interstellar: [interstellar] });
      const out = await handleTmdb(
        { method: 'GET', path: '/browse', query: { q: 'intersteler', type: 'all', sort: 'relevance' }, ip: '1' },
        d,
      );
      expect(body(out).corrected).toBe('Interstellar');
      expect(body(out).results.map((m) => m.title)).toEqual(['Interestelar']);
    });

    it('half a title, articles and all: the famous one first', async () => {
      const film = (id: number, title: string, votes: number) => ({ id, media_type: 'movie', title, vote_count: votes });
      const guardians = film(1, 'Guardianes de la Galaxia', 28000);
      // As TMDB does: every word must be there, and "los" isn't in it.
      const d = deps({
        'los guardianes de': [film(2, 'Los guardianes del bosque', 3), film(3, 'Los guardianes de la noche', 12)],
        guardianes: [film(4, 'Guardianes', 5), guardians],
      });
      for (const path of ['/search', '/browse']) {
        const out = await handleTmdb({ method: 'GET', path, query: { q: 'Los guardianes de' }, ip: '1' }, d);
        expect(body(out).results[0]!.title).toBe('Guardianes de la Galaxia');
        expect(body(out).results).toHaveLength(4);
        expect(body(out).corrected).toBeUndefined();
      }
    });

    it('the famous one goes first by another of its names too', async () => {
      const show = (id: number, name: string, votes: number) => ({ id, media_type: 'tv', name, vote_count: votes });
      const d = deps({
        'ataque a los titanes': [
          show(1, 'Ataque A Los Titanes: Junior High', 90),
          show(2, 'Ataque de los Titanes', 300),
          show(3, 'Attack on Titan', 7000),
        ],
      });
      for (const path of ['/search', '/browse']) {
        const out = await handleTmdb({ method: 'GET', path, query: { q: 'ataque a los titanes' }, ip: '1' }, d);
        expect(body(out).results[0]!.title).toBe('Attack on Titan');
      }
    });

    it('known, and found twice over: shown once', async () => {
      const guardians = { id: 9, title: 'Guardianes de la Galaxia', vote_count: 28000 };
      const fetch = vi.fn<Fetch>(async (url) => {
        const u = new URL(url);
        const at = u.searchParams.get('query');
        // The known titles and the words without "los" and "de" both have it.
        if (u.pathname.endsWith('/discover/movie')) return res(200, { results: [guardians], total_pages: 1 });
        if (at === 'guardianes') return res(200, { results: [{ ...guardians, media_type: 'movie' }], total_pages: 1 });
        return res(200, { results: [], total_pages: 1 });
      });
      for (const path of ['/search', '/browse']) {
        const d = { ...deps({}), fetch, knownTitles: undefined };
        resetTmdbMemory();
        const out = await handleTmdb({ method: 'GET', path, query: { q: 'los guardianes de' }, ip: '1' }, d);
        expect(body(out).results.map((m) => m.title)).toEqual(['Guardianes de la Galaxia']);
      }
    });

    it('a typo that finds something unknown still brings the known one', async () => {
      const row = (r: object) => res(200, { results: [r], total_pages: 1 });
      const fetch = vi.fn<Fetch>(async (url) => {
        const u = new URL(url);
        if (u.pathname.endsWith('/discover/movie')) return row({ id: 9, title: 'Guardianes de la Galaxia', vote_count: 28000 });
        if (u.pathname.endsWith('/discover/tv')) return row({ id: 8, name: 'Dark', vote_count: 9000 });
        return row({ id: 5, media_type: 'movie', title: 'Gardianes de la galaxia', vote_count: 1 });
      });
      const d = { ...deps({}), fetch, knownTitles: undefined };
      const ask = (type: string) =>
        handleTmdb({ method: 'GET', path: '/search', query: { q: 'gardianes de la', lang: 'es', type }, ip: '1' }, d);
      expect(body(await ask('all')).results.map((m) => m.title)).toEqual(['Guardianes de la Galaxia', 'Gardianes de la galaxia']);
      // Only series: no movie comes in.
      expect(body(await ask('tv')).results.map((m) => m.title)).not.toContain('Guardianes de la Galaxia');
    });

    it('leaves alone a search that found it, and later pages', async () => {
      const d = deps({ interstellar: [interstellar] });
      const out = await handleTmdb({ method: 'GET', path: '/search', query: { q: 'interstellar' }, ip: '1' }, d);
      expect(body(out).corrected).toBeUndefined();
      const later = await handleTmdb({ method: 'GET', path: '/search', query: { q: 'intersteler', page: '2' }, ip: '1' }, d);
      expect(body(later).corrected).toBeUndefined();
      expect(d.asked).toEqual(['interstellar', 'intersteler']);
    });
  });
});
