import { describe, expect, it, vi } from 'vitest';

import { bare, basedOnGame, gameNames, gameTier, searchNames, segments, titleTier, withoutSequel } from '../src/adaptations.js';
import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbResponse } from '../src/handler.js';
import { type Fetch, mapFranchises, TwitchToken } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { toDetails } from '../src/tmdb.js';
import { handleTmdb, type ImdbRating, type TmdbResponse } from '../src/tmdb_handler.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

describe('names', () => {
  it('are bare: no case, accents, punctuation, "The" nor "Movie"', () => {
    expect(bare('The Super Mario Bros. Movie')).toBe('super mario bros');
    expect(bare('Super Mario Bros. La película')).toBe('super mario bros');
    expect(bare('A Minecraft Movie')).toBe('minecraft');
    expect(bare("Assassin's Creed")).toBe('assassins creed');
    expect(bare('Pokémon: Detective Pikachu')).toBe('pokemon detective pikachu');
    expect(bare('Ratchet & Clank')).toBe('ratchet and clank');
    expect(bare('龍が如く')).toBe('龍が如く');
  });

  it('lose their number or edition, not their words', () => {
    expect(withoutSequel('resident evil 4')).toBe('resident evil');
    expect(withoutSequel('last of us part ii')).toBe('last of us');
    expect(withoutSequel('final fantasy vii remake')).toBe('final fantasy');
    expect(withoutSequel('cyberpunk 2077')).toBe('cyberpunk');
    expect(withoutSequel('resident evil village')).toBe('resident evil village');
    expect(withoutSequel('halo')).toBe('halo');
  });

  it('split titles into their parts', () => {
    expect(segments('Lara Croft: Tomb Raider')).toEqual(['lara croft tomb raider', 'lara croft', 'tomb raider']);
    expect(segments('Street Fighter - The Legend of Chun-Li')).toContain('legend of chun li');
  });
});

describe('a game to its adaptations (by name)', () => {
  const tier = (title: string, game: string, franchises: string[] = []) => titleTier([title], gameNames(game, franchises));

  it('finds the same name, first', () => {
    expect(tier('The Last of Us', 'The Last of Us')).toBe(0);
    expect(tier('Uncharted', 'Uncharted')).toBe(0);
    expect(tier('Lara Croft: Tomb Raider', 'Tomb Raider')).toBe(0);
    expect(tier('Kingsglaive: Final Fantasy XV', 'Final Fantasy XV')).toBe(0);
    expect(tier('Sonic the Hedgehog 2', 'Sonic the Hedgehog 2')).toBe(0);
    expect(tier('A Minecraft Movie', 'Minecraft')).toBe(0);
    expect(tier('Five Nights at Freddy’s', "Five Nights at Freddy's")).toBe(0);
  });

  it('then the same series or franchise', () => {
    expect(tier('Resident Evil: Welcome to Raccoon City', 'Resident Evil 4', ['Resident Evil'])).toBe(1);
    expect(tier('Resident Evil', 'Resident Evil Village', ['Resident Evil'])).toBe(1);
    expect(tier('The Last of Us', 'The Last of Us Part II')).toBe(1);
    expect(tier('Mortal Kombat II', 'Mortal Kombat 1')).toBe(1);
    expect(tier('Halo', 'Halo Infinite', ['Halo'])).toBe(1);
    expect(tier('Halo Legends', 'Halo Infinite', ['Halo'])).toBe(1);
    expect(tier('The Super Mario Bros. Movie', 'Super Mario Odyssey', ['Super Mario'])).toBe(1);
    expect(tier('Pokémon Detective Pikachu', 'Pokémon Scarlet', ['Pokémon'])).toBe(1);
    expect(tier('Cyberpunk: Edgerunners', 'Cyberpunk 2077')).toBe(1);
    expect(tier('Need for Speed', 'Need for Speed Heat', ['Need for Speed'])).toBe(1);
  });

  it("never a name merely inside another, nor a game's own name in front of more words", () => {
    expect(tier('Hollow Man', 'Hollow Knight')).toBeNull();
    expect(tier('Halloween', 'Halo')).toBeNull();
    expect(tier('Mind Control', 'Control')).toBeNull();
    expect(tier('Final Fantasy: The Spirits Within', 'Final')).toBeNull();
    expect(tier('Inside Out', 'Inside')).toBeNull();
    expect(tier('Up', 'Up')).toBeNull();
    expect(tier('Super Mario Bros.', 'Mario Kart 8', ['Mario Kart'])).toBeNull();
  });

  it('searches the first part and the franchises, at most three', () => {
    expect(searchNames(gameNames('Halo Infinite', ['Halo']))).toEqual(['halo infinite', 'halo']);
    expect(searchNames(gameNames('Uncharted 4: A Thief’s End', ['Uncharted']))).toEqual(['uncharted 4', 'uncharted']);
  });
});

describe('a movie to the games it comes from (by name)', () => {
  const tier = (game: string, franchises: string[], ...titles: string[]) => gameTier({ name: game, franchises }, titles);

  it('finds the same name, then the series and franchise', () => {
    expect(tier("Uncharted: Drake's Fortune", ['Uncharted'], 'Uncharted')).toBe(0);
    expect(tier("Uncharted 4: A Thief's End", ['Uncharted'], 'Uncharted')).toBe(1);
    expect(tier('Super Mario Bros.', ['Super Mario'], 'The Super Mario Bros. Movie')).toBe(0);
    expect(tier('Super Mario Bros. Wonder', ['Super Mario'], 'The Super Mario Bros. Movie')).toBe(1);
    expect(tier('The Last of Us Part II', ['The Last of Us'], 'The Last of Us')).toBe(1);
    expect(tier('Tomb Raider', [], 'Lara Croft: Tomb Raider')).toBe(0);
  });

  it('not another game that merely begins the same', () => {
    expect(tier('Uncharted Waters', ['Uncharted Waters'], 'Uncharted')).toBeNull();
    expect(tier('Halo Wars', [], 'Halo')).toBeNull();
    expect(tier('Hollow Knight', [], 'Hollow Man')).toBeNull();
  });
});

describe('TMDB keywords', () => {
  it('say a title comes from a game, for movies and series alike', () => {
    expect(basedOnGame({ keywords: [{ id: 41645, name: 'based on video game' }] })).toBe(true);
    expect(basedOnGame({ results: [{ id: 1, name: 'Based on Video Game' }] })).toBe(true);
    expect(basedOnGame({ keywords: [{ id: 818, name: 'based on novel or book' }] })).toBe(false);
    expect(basedOnGame(undefined)).toBe(false);
  });

  it('reach the ficha', () => {
    const raw = { id: 1, title: 'Uncharted', keywords: { keywords: [{ id: 41645, name: 'based on video game' }] } };
    expect(toDetails(raw, null)!.basedOnGame).toBe(true);
    expect(toDetails({ id: 2, title: 'Dune' }, null)!.basedOnGame).toBe(false);
  });
});

describe('GET /adaptations', () => {
  const row = (o: Record<string, unknown>) => ({
    media_type: 'movie',
    poster_path: '/p.jpg',
    vote_count: 3000,
    vote_average: 7,
    popularity: 50,
    ...o,
  });
  const fromGame = { keywords: [{ id: 41645, name: 'based on video game' }] };
  const fromBook = { keywords: [{ id: 818, name: 'based on novel or book' }] };

  function deps(search: Record<string, unknown[]>, keywords: Record<string, unknown>) {
    const fetch = vi.fn<Fetch>(async (url) => {
      const u = new URL(url);
      if (u.pathname === '/3/search/multi') return res(200, { results: search[u.searchParams.get('query')!] ?? [] });
      const kw = /\/3\/(movie|tv)\/(\d+)\/keywords/.exec(u.pathname);
      if (kw) return res(200, keywords[`${kw[1]}:${kw[2]}`] ?? { keywords: [], results: [] });
      return res(404, {});
    });
    return {
      fetch,
      credential: () => 'v3key',
      omdbKey: () => '',
      cache: new TtlCache<TmdbResponse>(100),
      imdbCache: new TtlCache<ImdbRating>(100),
      limiter: new RateLimiter(100, 100),
    };
  }
  const get = (query: Record<string, string>) => ({ method: 'GET', path: '/adaptations', query, ip: '1.2.3.4' });
  const ids = (out: TmdbResponse) => (out.body as { results: { id: number }[] }).results.map((m) => m.id);

  it('finds the series for its game, and nothing that only shares the name', async () => {
    const d = deps(
      {
        'last of us': [
          row({ id: 100088, media_type: 'tv', name: 'The Last of Us', original_name: 'The Last of Us', popularity: 300 }),
          // A documentary about it, not made from it: no keyword.
          row({ id: 5, title: 'Grounded: Making The Last of Us', original_title: 'Grounded: Making The Last of Us' }),
        ],
      },
      { 'tv:100088': { results: fromGame.keywords }, 'movie:5': { keywords: [] } },
    );
    const out = await handleTmdb(get({ names: 'The Last of Us' }), d);
    expect(out.status).toBe(200);
    expect(ids(out)).toEqual([100088]);
  });

  it('leaves out what comes from comics or books, fan films and titles without a poster', async () => {
    const d = deps(
      {
        'spider man 2': [row({ id: 558, title: 'Spider-Man 2', original_title: 'Spider-Man 2' })],
        'spider man': [
          row({ id: 557, title: 'Spider-Man', original_title: 'Spider-Man' }),
          row({ id: 9, title: 'Spider-Man: Lost Cause', original_title: 'Spider-Man: Lost Cause', vote_count: 4 }),
          row({ id: 10, title: 'Spider-Man: The Game Movie', original_title: 'Spider-Man: The Game Movie', poster_path: null }),
        ],
      },
      { 'movie:558': fromBook, 'movie:557': fromBook, 'movie:9': fromGame, 'movie:10': fromGame },
    );
    const out = await handleTmdb(get({ names: "Marvel's Spider-Man 2|Spider-Man" }), d);
    expect(ids(out)).toEqual([]);
    // The fan film and the one without a poster weren't even asked about.
    const asked = d.fetch.mock.calls.map(([u]) => new URL(u).pathname);
    expect(asked).not.toContain('/3/movie/9/keywords');
    expect(asked).not.toContain('/3/movie/10/keywords');
  });

  it('puts the same name before the rest of the franchise, the best known first', async () => {
    const d = deps(
      {
        'resident evil 4': [row({ id: 1, title: 'Resident Evil 4', original_title: 'Resident Evil 4', popularity: 5 })],
        'resident evil': [
          row({ id: 2, title: 'Resident Evil', original_title: 'Resident Evil', popularity: 40 }),
          row({ id: 3, title: 'Resident Evil: Welcome to Raccoon City', original_title: 'Resident Evil: Welcome to Raccoon City', popularity: 60 }),
          row({ id: 4, title: 'Resident Alien', original_title: 'Resident Alien', media_type: 'tv', name: 'Resident Alien' }),
          { media_type: 'person', id: 7, name: 'Milla Jovovich' },
        ],
      },
      { 'movie:1': fromGame, 'movie:2': fromGame, 'movie:3': fromGame },
    );
    const out = await handleTmdb(get({ names: 'Resident Evil 4|Resident Evil' }), d);
    expect(ids(out)).toEqual([1, 3, 2]);
  });

  it('one TMDB fails to answer about is asked again soon, not missing all day', async () => {
    const d = deps({ uncharted: [row({ id: 335988, title: 'Uncharted', original_title: 'Uncharted' })] }, { 'movie:335988': fromGame });
    const answers = d.fetch.getMockImplementation()!;
    d.fetch.mockImplementation(async (url, init) => (url.includes('/keywords') ? res(401, {}) : answers(url, init)));
    const failed = await handleTmdb(get({ names: 'Uncharted' }), d);
    expect(ids(failed)).toEqual([]);
    expect(failed.maxAge).toBe(600);
    d.fetch.mockImplementation(answers);
    expect((await handleTmdb(get({ names: 'Uncharted', lang: 'en' }), d)).maxAge).toBe(86400);
  });

  it('remembers what TMDB says, and refuses names too short to mean anything', async () => {
    const d = deps({ uncharted: [row({ id: 335988, title: 'Uncharted', original_title: 'Uncharted' })] }, { 'movie:335988': fromGame });
    await handleTmdb(get({ names: 'Uncharted' }), d);
    const calls = d.fetch.mock.calls.length;
    await handleTmdb(get({ names: 'Uncharted', lang: 'en' }), d);
    // Another language searches again, but the keyword is known.
    expect(d.fetch.mock.calls.length).toBe(calls + 1);
    expect((await handleTmdb(get({ names: 'Up' }), d)).status).toBe(400);
    expect((await handleTmdb(get({}), d)).status).toBe(400);
  });

  it("a failed keyword ask is a no, and isn't remembered", async () => {
    let fail = true;
    const d = deps({ uncharted: [row({ id: 335988, title: 'Uncharted', original_title: 'Uncharted' })] }, {});
    const base = d.fetch.getMockImplementation()!;
    d.fetch.mockImplementation(async (url, init) =>
      url.includes('/keywords') ? (fail ? res(500, {}) : res(200, fromGame)) : base(url, init),
    );
    expect(ids(await handleTmdb(get({ names: 'Uncharted' }), d))).toEqual([]);
    fail = false;
    expect(ids(await handleTmdb(get({ names: 'Uncharted', lang: 'en' }), d))).toEqual([335988]);
  });
});

describe('GET /originals', () => {
  const game = (o: Record<string, unknown>) => ({
    cover: { image_id: 'c' },
    total_rating_count: 200,
    first_release_date: Date.UTC(2010, 0, 1) / 1000,
    ...o,
  });
  const year = (y: number) => Date.UTC(y, 0, 1) / 1000;

  function deps(byQuery: Record<string, unknown[]>) {
    const fetch = vi.fn<Fetch>(async (url, init) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      const q = /search "([^"]*)"/.exec(init?.body ?? '')?.[1] ?? '';
      return res(200, byQuery[q] ?? []);
    });
    return {
      fetch,
      token: new TwitchToken(fetch, () => 'id', () => 'secret'),
      clientId: () => 'id',
      cache: new TtlCache<IgdbResponse>(100),
      limiter: new RateLimiter(100, 100),
    };
  }
  const get = (query: Record<string, string>) => ({ method: 'GET', path: '/originals', query, ip: '1.2.3.4' });
  const names = (out: IgdbResponse) => (out.body as { results: { name: string }[] }).results.map((g) => g.name);

  it('finds the games a movie comes from, and not their namesakes', async () => {
    const uncharted = { name: 'Uncharted' };
    const d = deps({
      uncharted: [
        game({ id: 1, name: "Uncharted: Drake's Fortune", franchises: [uncharted], total_rating_count: 900, first_release_date: year(2007) }),
        game({ id: 2, name: "Uncharted 4: A Thief's End", franchises: [uncharted], total_rating_count: 2000, first_release_date: year(2016) }),
        game({ id: 3, name: 'Uncharted Waters', franchises: [{ name: 'Uncharted Waters' }], first_release_date: year(1990) }),
        // Barely known, or out after the movie: not its original.
        game({ id: 4, name: 'Uncharted: Fight for Fortune', total_rating_count: 3 }),
        game({ id: 5, name: 'Uncharted: Legacy of Thieves Collection', franchises: [uncharted], game_type: 3 }),
        game({ id: 6, name: 'Uncharted 5', franchises: [uncharted], first_release_date: year(2027) }),
      ],
    });
    const out = await handleIgdb(get({ names: 'Uncharted', year: '2022' }), d);
    expect(out.status).toBe(200);
    expect(names(out)).toEqual(["Uncharted: Drake's Fortune", "Uncharted 4: A Thief's End"]);
  });

  it('searches the parts of a title too', async () => {
    const d = deps({
      'lara croft tomb raider': [],
      'lara croft': [],
      'tomb raider': [game({ id: 7, name: 'Tomb Raider', franchises: [{ name: 'Tomb Raider' }], first_release_date: year(1996) })],
    });
    const out = await handleIgdb(get({ names: 'Lara Croft: Tomb Raider', year: '2001' }), d);
    expect(names(out)).toEqual(['Tomb Raider']);
    expect((await handleIgdb(get({ names: 'It' }), d)).status).toBe(400);
  });
});

describe('IGDB franchises', () => {
  it('are each named once, the main one first', () => {
    expect(
      mapFranchises({
        franchise: { name: 'Resident Evil' },
        franchises: [{ name: 'Resident Evil' }, { name: 'Biohazard' }],
        collections: [{ name: 'resident evil' }, { name: 'Resident Evil 4' }],
      }),
    ).toEqual(['Resident Evil', 'Biohazard', 'Resident Evil 4']);
    expect(mapFranchises({})).toEqual([]);
  });
});
