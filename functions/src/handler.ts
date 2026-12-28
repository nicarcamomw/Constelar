import { TtlCache } from './cache.js';
import { byRelease, type GameDetails, type GameResult, cleanSearch, pickSaga, sagaOfQuery, sagaQuery,
  sagaWorthy, studioGamesQuery, studioQuery, timesToBeatQuery, toTimeToBeat, gameQuery, knownGamesQuery, mapFranchises, NOT_A_GAME, originalsQuery, timeToBeatQuery, idsQuery, queryGames, searchQuery, similarIdsQuery, toDetails, toResult, trendingQuery, unport } from './igdb.js';
import { browseKey, browseQuery, GENRE_IDS, keywordIdsQuery, numeralTwin, parseBrowse, rankSearch, sortPage } from './browse.js';
import type { Limiter } from './rate_limit.js';
import { bare, gameTier, MAX_SHOWN, MIN_RATINGS, segments } from './adaptations.js';
import { correct, Dictionary, found, type Known } from './fuzzy.js';
import { handleSteam, type SteamDeps } from './steam.js';
import { TRANSLATED, type Translator } from './translate.js';

export interface IgdbRequest {
  method: string;
  /** /search, /game, /similar or /trending */
  path: string;
  query: Record<string, string>;
  ip: string;
}

export interface IgdbResponse {
  status: number;
  body: unknown;
  /** Seconds the client (and CDN) may keep it. */
  maxAge: number;
}

export interface IgdbDeps extends SteamDeps {
  cache: TtlCache<IgdbResponse>;
  limiter: Limiter;
  now?: () => number;
  /** Puts /game summaries in the asked language; without it they stay in English. */
  translator?: Translator;
  /** The games searches are corrected to (tests give their own). */
  knownGames?: Dictionary;
}

/** How long a search waits for the dictionary being built (once a day). */
const DICTIONARY_WAIT_MS = 2500;

/** One per instance, built on the first search that needs it. */
let knownGames: Dictionary | null = null;

/** How long /warm waits for the dictionary to be built: answered before
 * the despertador stops waiting (10 s), so it is built while asked. */
const WARM_WAIT_MS = 8000;

function knownGamesOf(deps: IgdbDeps): Dictionary {
  if (deps.knownGames) return deps.knownGames;
  knownGames ??= new Dictionary(async () => {
    const pages = await Promise.all(
      [0, 500, 1000, 1500].map((o) => queryGames(deps.fetch, deps.token, deps.clientId(), knownGamesQuery(o))),
    );
    const out: Known[] = [];
    for (const raw of pages.flat()) {
      if (typeof raw.name !== 'string') continue;
      if (typeof raw.game_type === 'number' && NOT_A_GAME.has(raw.game_type)) continue;
      const votes = typeof raw.total_rating_count === 'number' ? raw.total_rating_count : 0;
      out.push({ title: raw.name, votes });
      // Its other names too ("Biohazard 4"), less likely meant.
      for (const alt of Array.isArray(raw.alternative_names) ? (raw.alternative_names as { name?: unknown }[]) : []) {
        if (typeof alt?.name === 'string' && /^[\p{Script=Latin}\d\s\p{P}]+$/u.test(alt.name)) {
          out.push({ title: alt.name, votes: votes / 4 });
        }
      }
    }
    return out;
  });
  return knownGames;
}

/**
 * When nothing found looks like what was typed: the known game it most
 * likely meant, or null (also when the dictionary isn't ready: [retrySoon]).
 */
async function meant(q: string, names: string[], deps: IgdbDeps): Promise<{ title: string } | null | 'retrySoon'> {
  if (found(q, names)) return null;
  const known = await knownGamesOf(deps).get(DICTIONARY_WAIT_MS);
  if (!known) return 'retrySoon';
  return correct(q, known);
}

const TTL = { search: 3600, game: 86400, similar: 86400, trending: 6 * 3600, browse: 3600, originals: 86400, saga: 86400, studio: 86400, ttb: 86400 };

/**
 * GET /search?q=zelda&limit=20 → { results: GameResult[] }
 * GET /game?id=1942&lang=es   → { game: GameDetails | null }  (each platform's launch, screenshots,
 *                                videos, companies, modes, time to beat, and the summary and story
 *                                in [lang] when they can be translated)
 * GET /similar?id=1942&limit=12 → { results: GameResult[] }  (IGDB's similar games, in its order)
 * GET /trending?limit=20      → { results: GameResult[] }
 * GET /originals?names=The Super Mario Bros. Movie|Super Mario Bros.&year=2023
 *                             → { results: GameResult[] }  (the games a movie or series
 *                                comes from: matched by name, series or franchise, out by
 *                                [year], with players behind them; the best known first)
 * GET /saga?id=1942          → { name: string | null, results: GameResult[] }  (the worlds of its
 *                                series, else its franchise, oldest first; none when it's alone)
 * GET /studio?id=421          → { studio: { id, name, logoId, country } | null, results: GameResult[] }
 *                                (the best known worlds it made, newest first)
 * GET /ttb?ids=1942,7346      → { times: { [id]: TimeToBeat } }  (each one's time, when known)
 * GET /steam?user=gabelogannewell → a Steam library, each game with IGDB's (steam.ts)
 * GET /browse?q=&platforms=playstation,pc&genre=RPG&era=2010s&sort=rating&offset=0
 *                             → { results: GameResult[], next: number | null }  (search and explore
 *                                with filters, a page at a time; [next] is the next page's offset)
 */
export async function handleIgdb(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  if (req.method === 'OPTIONS') return { status: 204, body: '', maxAge: 0 };
  if (req.method !== 'GET') return { status: 405, body: { error: 'method' }, maxAge: 0 };

  const path = req.path.replace(/\/+$/, '') || '/';
  if (path === '/browse') return browse(req, deps);
  if (path === '/saga') return saga(req, deps);
  if (path === '/studio') return studio(req, deps);
  if (path === '/ttb') return times(req, deps);
  if (path === '/steam') return handleSteam(req, deps);
  // The despertador's: the dictionary of known games is built here, while
  // it waits, not on the first search someone gets wrong.
  if (path === '/warm') {
    const known = await knownGamesOf(deps).get(WARM_WAIT_MS);
    return { status: 200, body: { known: known?.length ?? 0 }, maxAge: 0 };
  }
  const limit = clamp(Number(req.query.limit ?? 20), 1, 30);
  let key: string;
  let ttl: number;
  let single = false;
  // Only /game translates; the lists keep IGDB's English.
  const lang = (req.query.lang ?? '').slice(0, 2).toLowerCase();
  const translateTo = deps.translator && TRANSLATED.has(lang) ? lang : null;
  const run = (body: string) => queryGames(deps.fetch, deps.token, deps.clientId(), body);
  let rows: () => Promise<Record<string, unknown>[]>;
  // The originals of ports, for a list to show them in their place.
  const parentsOf = (ids: number[]) => run(idsQuery(ids, ids.length));
  // What /search looks for, to correct it when nothing looks like it.
  let searched = '';

  switch (path) {
    case '/search': {
      const q = cleanSearch(req.query.q ?? '').toLowerCase();
      if (q.length < 2) return { status: 400, body: { error: 'q' }, maxAge: 0 };
      searched = q;
      key = `s4:${limit}:${q}`;
      rows = async () => {
        // Its numbers the other way too (7 and VII), both looks at once.
        const twin = numeralTwin(q);
        const [found, more] = await Promise.all([
          run(searchQuery(q, limit)),
          twin ? run(searchQuery(twin.toLowerCase(), limit)).catch(() => []) : Promise.resolve([]),
        ]);
        const seen = new Set(found.map((r) => r.id));
        return rankSearch([...found, ...more.filter((r) => !seen.has(r.id))], q);
      };
      ttl = TTL.search;
      break;
    }
    case '/game': {
      const id = Number(req.query.id);
      if (!Number.isInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = `g10:${id}:${translateTo ?? 'en'}`;
      rows = async () => {
        // The game and how long it takes, at once; the time is optional.
        const [game, ttb] = await Promise.all([
          run(gameQuery(id)),
          queryGames(deps.fetch, deps.token, deps.clientId(), timeToBeatQuery(id), 'game_time_to_beats').catch((err) => {
            // Without it for a little while, not all day.
            ttl = 600;
            deps.log?.('time to beat failed', err);
            return [];
          }),
        ]);
        return game.map((g) => ({ ...g, __ttb: ttb[0] }));
      };
      ttl = TTL.game;
      single = true;
      break;
    }
    case '/similar': {
      const id = Number(req.query.id);
      if (!Number.isInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = `r3:${limit}:${id}`;
      ttl = TTL.similar;
      rows = async () => {
        const [game] = await run(similarIdsQuery(id));
        const ids = Array.isArray(game?.similar_games)
          ? (game.similar_games as unknown[]).filter((n): n is number => typeof n === 'number')
          : [];
        if (ids.length === 0) return [];
        const order = new Map(ids.map((n, i) => [n, i]));
        const found = await run(idsQuery(ids, limit));
        return found.sort((a, b) => (order.get(a.id as number) ?? 99) - (order.get(b.id as number) ?? 99));
      };
      break;
    }
    case '/originals': {
      const names = (req.query.names ?? '')
        .split('|')
        .map((n) => n.replace(/\s+/g, ' ').trim().slice(0, 80))
        .filter((n) => bare(n).length >= 3)
        .slice(0, 4);
      if (names.length === 0) return { status: 400, body: { error: 'names' }, maxAge: 0 };
      const asked = Number(req.query.year);
      const year = Number.isInteger(asked) && asked > 1900 && asked < 3000 ? asked : null;
      // The whole names first, then their parts ("Lara Croft: Tomb Raider" → "tomb raider").
      const queries = [...new Set([...names.map(bare), ...names.flatMap((n) => segments(n).slice(1))])]
        .filter((q) => q.length >= 3)
        .slice(0, 3);
      key = `o2:${year ?? '-'}:${queries.join('|')}`;
      ttl = TTL.originals;
      rows = async () => {
        const found = (await Promise.all(queries.map((q) => run(originalsQuery(q))))).flat();
        const best = new Map<number, { raw: Record<string, unknown>; tier: number; count: number }>();
        for (const raw of found) {
          const g = toResult(raw);
          if (!g || !g.coverId || g.year === null) continue;
          // An original comes first: a game out after the adaptation isn't one.
          if (year !== null && g.year > year) continue;
          const count = typeof raw.total_rating_count === 'number' ? raw.total_rating_count : 0;
          if (count < MIN_RATINGS) continue;
          const tier = gameTier({ name: g.name, franchises: mapFranchises(raw) }, names);
          if (tier === null) continue;
          const had = best.get(g.id);
          if (!had || tier < had.tier) best.set(g.id, { raw, tier, count });
        }
        return [...best.values()]
          .sort((a, b) => a.tier - b.tier || b.count - a.count)
          .slice(0, MAX_SHOWN)
          .map((b) => b.raw);
      };
      break;
    }
    case '/trending': {
      key = `t3:${limit}`;
      const now = (deps.now ?? Date.now)() / 1000;
      rows = () => run(trendingQuery(now, limit));
      ttl = TTL.trending;
      break;
    }
    default:
      return { status: 404, body: { error: 'path' }, maxAge: 0 };
  }

  const cached = deps.cache.get(key);
  if (cached) return cached;
  if (!deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };

  try {
    const found = await rows();
    const games = (single ? found : await unport(found, parentsOf))
      .map((raw) => (single ? toDetails(raw, raw.__ttb as Record<string, unknown> | undefined) : toResult(raw)))
      .filter((g): g is GameResult => g !== null);
    if (single && translateTo && games[0]) {
      const game = games[0] as GameDetails;
      // The summary and the story, at once; each stays in English if it fails.
      const tr = async (text: string | null) => {
        if (!text) return null;
        try {
          return await deps.translator!.translate(text, translateTo);
        } catch (err) {
          deps.log?.('translation failed', err);
          return null;
        }
      };
      const [summary, storyline] = await Promise.all([tr(game.summary), tr(game.storyline)]);
      if (summary) {
        game.summary = summary;
        game.summaryLang = translateTo;
      }
      if (storyline) {
        game.storyline = storyline;
        game.storylineLang = translateTo;
      }
      // Something still in English: try again before long instead of keeping it a day.
      if ((game.summary && !summary) || (game.storyline && !storyline)) ttl = 600;
    }
    let results = games;
    let corrected: string | null = null;
    if (searched) {
      const m = await meant(searched, games.map((g) => g.name), deps).catch(() => null);
      if (m === 'retrySoon') {
        ttl = 60;
      } else if (m) {
        const again = (await unport(rankSearch(await run(searchQuery(m.title.toLowerCase(), limit)), m.title), parentsOf))
          .map(toResult)
          .filter((g): g is GameResult => g !== null);
        results = mergeById(again, games);
        corrected = m.title;
      }
    }
    const out: IgdbResponse = single
      ? { status: 200, body: { game: games[0] ?? null }, maxAge: ttl }
      : { status: 200, body: { results: results.slice(0, limit), ...(corrected ? { corrected } : {}) }, maxAge: ttl };
    deps.cache.set(key, out, ttl);
    return out;
  } catch (err) {
    deps.log?.('igdb request failed', err);
    return { status: 502, body: { error: 'upstream' }, maxAge: 0 };
  }
}

/** [first], then what of [then] it doesn't hold. */
function mergeById<T extends { id: number }>(first: T[], then: T[]): T[] {
  const seen = new Set(first.map((g) => g.id));
  return [...first, ...then.filter((g) => !seen.has(g.id))];
}

function clamp(n: number, min: number, max: number): number {
  return Number.isFinite(n) ? Math.min(max, Math.max(min, Math.trunc(n))) : min;
}

/** The keyword ids some genres and occasions need (Metroidvania, Christmas...), asked once per instance. */
let keywordIds: Promise<Map<string, number>> | null = null;

/** Forgets the keyword ids (tests). */
export function resetBrowseMemory(): void {
  keywordIds = null;
  knownGames = null;
}

async function browse(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  const f = parseBrowse(req.query);
  if (!f) return { status: 400, body: { error: 'filters' }, maxAge: 0 };
  const key = browseKey(f);
  const cached = deps.cache.get(key);
  if (cached) return cached;
  if (!deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };
  const run = (body: string, endpoint?: string) =>
    queryGames(deps.fetch, deps.token, deps.clientId(), body, endpoint);
  try {
    let ids = new Map<string, number>();
    if (f.occasion || (f.genre && GENRE_IDS[f.genre].keywords)) {
      keywordIds ??= run(keywordIdsQuery(), 'keywords').then((rows) => {
        const m = new Map<string, number>();
        for (const r of rows) if (typeof r.slug === 'string' && typeof r.id === 'number') m.set(r.slug, r.id);
        return m;
      });
      try {
        ids = await keywordIds;
      } catch (err) {
        // These genres are only keywords (and an occasion mostly): without
        // them the answer would be "nothing", and kept. The app offers to try again instead.
        keywordIds = null;
        throw err;
      }
    }
    const now = (deps.now ?? Date.now)() / 1000;
    const page = async (g: typeof f) => {
      const body = browseQuery(g, ids, now);
      const asked = Number(/limit (\d+);/.exec(body)![1]);
      const found = await run(body);
      const ranked = g.q && g.sort === 'relevance' ? rankSearch(found, g.q) : found;
      const rows = await unport(ranked, (ids) => run(idsQuery(ids, ids.length)));
      return {
        games: sortPage(
          rows.map(toResult).filter((x): x is GameResult => x !== null),
          g.sort,
        ),
        next: found.length >= asked && g.offset + asked <= 480 ? g.offset + asked : null,
      };
    };
    let { games, next } = await page(f);
    let corrected: string | null = null;
    let ttl = TTL.browse;
    // Words that found nothing like them, on the first page: perhaps a typo.
    if (f.q && f.offset === 0) {
      const m = await meant(f.q, games.map((g) => g.name), deps).catch(() => null);
      if (m === 'retrySoon') {
        ttl = 60;
      } else if (m) {
        const again = await page({ ...f, q: cleanSearch(m.title).toLowerCase() });
        games = mergeById(again.games, games);
        // One page: the next ones would be of the words as typed.
        next = null;
        corrected = m.title;
      }
    }
    const out: IgdbResponse = {
      status: 200,
      // The occasion said back: the app knows by it that it was understood.
      body: { results: games, next, ...(corrected ? { corrected } : {}), ...(f.occasion ? { occasion: f.occasion } : {}) },
      maxAge: ttl,
    };
    deps.cache.set(key, out, ttl);
    return out;
  } catch (err) {
    deps.log?.('igdb browse failed', err);
    return { status: 502, body: { error: 'upstream' }, maxAge: 0 };
  }
}

/** A positive whole id from [v], or null. */
function idOf(v: string | undefined): number | null {
  const n = Number(v);
  return Number.isInteger(n) && n > 0 ? n : null;
}

/**
 * The shared steps of /saga, /studio and /ttb: the cache, the limit per
 * caller, and IGDB's failures as a 502 (never kept).
 */
async function answer(
  req: IgdbRequest,
  deps: IgdbDeps,
  key: string,
  ttl: number,
  make: (run: (body: string, endpoint?: string) => Promise<Record<string, unknown>[]>) => Promise<unknown>,
): Promise<IgdbResponse> {
  const cached = deps.cache.get(key);
  if (cached) return cached;
  if (!deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };
  const run = (body: string, endpoint?: string) => queryGames(deps.fetch, deps.token, deps.clientId(), body, endpoint);
  try {
    const out: IgdbResponse = { status: 200, body: await make(run), maxAge: ttl };
    deps.cache.set(key, out, ttl);
    return out;
  } catch (err) {
    deps.log?.(`igdb ${req.path} failed`, err);
    return { status: 502, body: { error: 'upstream' }, maxAge: 0 };
  }
}

async function saga(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  const id = idOf(req.query.id);
  if (id === null) return { status: 400, body: { error: 'id' }, maxAge: 0 };
  return answer(req, deps, `sg2:${id}`, TTL.saga, async (run) => {
    const which = pickSaga((await run(sagaOfQuery(id)))[0]);
    if (!which) return { name: null, results: [] };
    const now = (deps.now ?? Date.now)() / 1000;
    const found = sagaWorthy(await run(sagaQuery(which, now)), now, which.field, id);
    const rows = await unport(found, (ids) => run(idsQuery(ids, ids.length)));
    const games = byRelease(rows.map(toResult).filter((g): g is GameResult => g !== null));
    // The world alone in it: no saga to show.
    return games.length < 2 ? { name: null, results: [] } : { name: which.name, results: games };
  });
}

async function studio(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  const id = idOf(req.query.id);
  if (id === null) return { status: 400, body: { error: 'id' }, maxAge: 0 };
  return answer(req, deps, `st2:${id}`, TTL.studio, async (run) => {
    const [company] = await run(studioQuery(id), 'companies');
    if (!company || typeof company.name !== 'string') return { studio: null, results: [] };
    const ids = (list: unknown) =>
      Array.isArray(list) ? list.filter((n): n is number => typeof n === 'number') : [];
    // What it made; a publisher only, what it brought out.
    const made = ids(company.developed).length ? ids(company.developed) : ids(company.published);
    const logo = company.logo as { image_id?: unknown } | undefined;
    const rows = made.length ? await unport(await run(studioGamesQuery(made)), (ids) => run(idsQuery(ids, ids.length))) : [];
    return {
      studio: {
        id,
        name: company.name,
        logoId: typeof logo?.image_id === 'string' ? logo.image_id : null,
        country: typeof company.country === 'number' ? company.country : null,
      },
      results: byRelease(rows.map(toResult).filter((g): g is GameResult => g !== null), true),
    };
  });
}

async function times(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  const ids = [...new Set((req.query.ids ?? '').split(',').map((v) => idOf(v.trim())))]
    .filter((n): n is number => n !== null)
    .sort((a, b) => a - b)
    .slice(0, 50);
  if (ids.length === 0) return { status: 400, body: { error: 'ids' }, maxAge: 0 };
  return answer(req, deps, `tt1:${ids.join(',')}`, TTL.ttb, async (run) => {
    const out: Record<string, unknown> = {};
    for (const row of await run(timesToBeatQuery(ids), 'game_time_to_beats')) {
      const t = toTimeToBeat(row);
      if (t && typeof row.game_id === 'number') out[String(row.game_id)] = t;
    }
    return { times: out };
  });
}
