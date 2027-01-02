import { TtlCache } from './cache.js';
import { byRelease, type GameDetails, type GameResult, cleanSearch, containsQuery, pickSaga, sagaOfQuery, sagaQuery,
  sagaWorthy, studioGamesQuery, studioQuery, timesToBeatQuery, type TimeToBeat, toTimeToBeat, gameQuery, knownGamesQuery, mapFranchises, NOT_A_GAME, originalsQuery, timeToBeatQuery, idsQuery, queryGames, searchQuery, similarIdsQuery, toDetails, toResult, trendingQuery, unport } from './igdb.js';
import { type BrowseFilters, browseKey, browseQuery, countQuery, GENRE_IDS, keywordIdsQuery, isShortWorld, numeralTwin, parseBrowse, rankSearch, shortWorldsQuery, sortPage } from './browse.js';
import type { Limiter } from './rate_limit.js';
import { bare, gameTier, MAX_SHOWN, MIN_RATINGS, segments } from './adaptations.js';
import { correct, Dictionary, fitOf, found, type Known, matches } from './fuzzy.js';
import { type Guide, type Guides, shown, tellIn } from './guide.js';
import { handleSteam, type SteamDeps } from './steam.js';
import { inSteamWords, steamFeats } from './steam_feats.js';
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
  /** The games' ways and achievements; without them, none. */
  guides?: Guides;
  /** The games searches are corrected to (tests give their own). */
  knownGames?: Dictionary<Known & { id?: number }>;
}

/** How long a search waits for the dictionary being built (once a day). */
const DICTIONARY_WAIT_MS = 2500;

/** One per instance, built on the first search that needs it. */
let knownGames: Dictionary<KnownGame> | null = null;

/** How long /warm waits for the dictionary to be built: answered before
 * the despertador stops waiting (10 s), so it is built while asked. */
const WARM_WAIT_MS = 8000;

/** A known game's name, with its IGDB id. */
interface KnownGame extends Known {
  id?: number;
}

/** How long a search that already found something waits for it. */
const DICTIONARY_GLANCE_MS = 400;

/** An answer given without the dictionary, in seconds: by then it has likely
 * been read, and the same search does better. */
const SOON = 5;

/** The best known games that join a search's answer, at most. */
const MOST_KNOWN = 10;

function knownGamesOf(deps: IgdbDeps): Dictionary<KnownGame> {
  if (deps.knownGames) return deps.knownGames;
  knownGames ??= new Dictionary<KnownGame>(async () => {
    const pages = await Promise.all(
      [0, 500, 1000, 1500, 2000, 2500].map((o) => queryGames(deps.fetch, deps.token, deps.clientId(), knownGamesQuery(o))),
    );
    const out: KnownGame[] = [];
    for (const raw of pages.flat()) {
      if (typeof raw.name !== 'string') continue;
      if (typeof raw.game_type === 'number' && NOT_A_GAME.has(raw.game_type)) continue;
      const votes = typeof raw.total_rating_count === 'number' ? raw.total_rating_count : 0;
      const id = typeof raw.id === 'number' ? raw.id : undefined;
      out.push({ title: raw.name, votes, id });
      // Its other names too ("Biohazard 4"), less likely meant.
      for (const alt of Array.isArray(raw.alternative_names) ? (raw.alternative_names as { name?: unknown }[]) : []) {
        if (typeof alt?.name === 'string' && /^[\p{Script=Latin}\d\s\p{P}]+$/u.test(alt.name)) {
          out.push({ title: alt.name, votes: votes / 4, id });
        }
      }
    }
    return out;
  });
  return knownGames;
}

/** What a search found, the most relevant first. */
interface Widened {
  rows: Record<string, unknown>[];
  /** When nothing looks like what was typed: the known game it most likely
   * meant. */
  meant: string | null;
  /** The dictionary wasn't ready: worth asking again before long. */
  soon: boolean;
}

/**
 * What IGDB [found] for [q], with what it misses: the best known games that
 * fit the words, asked by id with [byIds] ("the last of", a typo, another
 * of a game's names); and, when nothing fits yet, those with the words
 * inside their name ([within]). The most relevant first.
 */
async function widen(
  q: string,
  rows: Record<string, unknown>[],
  deps: IgdbDeps,
  byIds: (ids: number[]) => Promise<Record<string, unknown>[]>,
  within: () => Promise<Record<string, unknown>[]>,
): Promise<Widened> {
  const nameOf = (r: Record<string, unknown>) => (typeof r.name === 'string' ? r.name : null);
  const fits = (r: Record<string, unknown>) => (fitOf(q, [nameOf(r)]) ?? -1) > 0;
  let isFound = found(q, rows.map(nameOf));
  const known = await knownGamesOf(deps)
    .get(isFound ? DICTIONARY_GLANCE_MS : DICTIONARY_WAIT_MS)
    .catch(() => null);
  const all = [...rows];
  const have = new Set(rows.map((r) => r.id));
  const names = new Map<number, string[]>();
  let half = false;
  // More than are shown: a game may fit by several of its names.
  for (const { known: k, fit } of matches(q, known ?? [], MOST_KNOWN * 3)) {
    if (k.id === undefined || (!names.has(k.id) && names.size >= MOST_KNOWN)) continue;
    names.set(k.id, [...(names.get(k.id) ?? []), k.title]);
    if (fit > 0) half = true;
  }
  const missing = [...names.keys()].filter((id) => !have.has(id));
  const add = async (ask: () => Promise<Record<string, unknown>[]>) => {
    // Extras: without them there's still what was found.
    const more = await ask().catch((err) => {
      deps.log?.('widening a search failed', err);
      return [];
    });
    for (const r of more) {
      if (have.has(r.id)) continue;
      have.add(r.id);
      all.push(r);
    }
  };
  if (missing.length > 0) await add(() => byIds(missing));
  if (!half && q.length >= 3 && !rows.some(fits)) {
    await add(within);
    isFound ||= all.some(fits);
  }
  return {
    rows: rankSearch(all, q, names),
    meant: isFound || half || !known ? null : (correct(q, known)?.title ?? null),
    soon: !known,
  };
}

const TTL = { search: 3600, game: 86400, similar: 86400, trending: 6 * 3600, browse: 3600, originals: 86400, guide: 86400, saga: 86400, studio: 86400, ttb: 86400 };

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
 * GET /guide?id=1942&lang=es  → { guide: Guide | null }  (its ways, stop by stop, and its
 *                                achievements, PlayStation's and Steam's, what each asks for
 *                                in [lang]; guide.ts, steam_feats.ts)
 * GET /steam?user=gabelogannewell → a Steam library, each game with IGDB's (steam.ts)
 * GET /browse?q=&platforms=playstation,pc&genre=RPG&era=2010s&length=short&sort=rating&offset=0
 *                             → { results: GameResult[], next: number | null }  (search and explore
 *                                with filters, a page at a time; [next] is the next page's offset)
 * GET /count?platforms=&genre=&era=…
 *                             → { total: number }  (about how many /browse has with those filters,
 *                                without words: IGDB doesn't count a text search)
 */
export async function handleIgdb(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  if (req.method === 'OPTIONS') return { status: 204, body: '', maxAge: 0 };
  if (req.method !== 'GET') return { status: 405, body: { error: 'method' }, maxAge: 0 };

  const path = req.path.replace(/\/+$/, '') || '/';
  if (path === '/browse') return browse(req, deps);
  if (path === '/count') return count(req, deps);
  if (path === '/saga') return saga(req, deps);
  if (path === '/studio') return studio(req, deps);
  if (path === '/ttb') return times(req, deps);
  if (path === '/guide') return guide(req, deps);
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
  // What /search found, to correct it when nothing looks like it.
  let widened: Widened | null = null;
  const search = async (q: string) => {
    // Its numbers the other way too (7 and VII), both looks at once.
    const twin = numeralTwin(q);
    const [first, more] = await Promise.all([
      run(searchQuery(q, limit)),
      twin ? run(searchQuery(twin.toLowerCase(), limit)).catch(() => []) : [],
    ]);
    const seen = new Set(first.map((r) => r.id));
    return widen(q, [...first, ...more.filter((r) => !seen.has(r.id))], deps, parentsOf, () => run(containsQuery(q)));
  };

  switch (path) {
    case '/search': {
      const q = cleanSearch(req.query.q ?? '').toLowerCase();
      if (q.length < 2) return { status: 400, body: { error: 'q' }, maxAge: 0 };
      key = `s5:${limit}:${q}`;
      rows = async () => (widened = await search(q)).rows;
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
    const { meant, soon } = (widened as Widened | null) ?? { meant: null, soon: false };
    if (soon) ttl = SOON;
    if (meant) {
      const more = rankSearch(await run(searchQuery(meant.toLowerCase(), limit)), meant);
      const again = (await unport(more, parentsOf)).map(toResult).filter((g): g is GameResult => g !== null);
      results = mergeById(again, games);
      corrected = meant;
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

/** How long the short worlds take, by id: asked once a day per instance. */
let shortWorlds: { at: number; times: Promise<Map<number, TimeToBeat>> } | null = null;

function shortTimes(now: number, run: (body: string, endpoint: string) => Promise<Record<string, unknown>[]>) {
  if (!shortWorlds || now - shortWorlds.at > TTL.ttb) {
    const mine = {
      at: now,
      times: run(shortWorldsQuery, 'game_time_to_beats').then((rows) => {
        const m = new Map<number, TimeToBeat>();
        for (const r of rows) {
          const t = isShortWorld(r) ? toTimeToBeat(r) : null;
          if (t) m.set(r.game_id as number, t);
        }
        return m;
      }),
    };
    shortWorlds = mine;
    // Not kept if it failed: the next one asks again.
    mine.times.catch(() => {
      if (shortWorlds === mine) shortWorlds = null;
    });
  }
  return shortWorlds.times;
}

/** Forgets the keyword ids (tests). */
export function resetBrowseMemory(): void {
  keywordIds = null;
  knownGames = null;
  shortWorlds = null;
}

type Run = (body: string, endpoint?: string) => Promise<Record<string, unknown>[]>;

/** The ids of the keywords [f] needs, if it needs any: asked once, then kept. */
async function keywordsFor(f: BrowseFilters, run: Run): Promise<Map<string, number>> {
  if (!f.occasion && !(f.genre && GENRE_IDS[f.genre].keywords)) return new Map();
  keywordIds ??= run(keywordIdsQuery(), 'keywords').then((rows) => {
    const m = new Map<string, number>();
    for (const r of rows) if (typeof r.slug === 'string' && typeof r.id === 'number') m.set(r.slug, r.id);
    return m;
  });
  try {
    return await keywordIds;
  } catch (err) {
    // These genres are only keywords (and an occasion mostly): without
    // them the answer would be "nothing", and kept. The app offers to try again instead.
    keywordIds = null;
    throw err;
  }
}

async function guide(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  const id = Number(req.query.id);
  if (!Number.isSafeInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
  const lang = (req.query.lang ?? '').slice(0, 2).toLowerCase();
  const tr = deps.translator && TRANSLATED.has(lang) ? deps.translator : null;
  const key = `q3:${id}:${tr ? lang : 'en'}`;
  const cached = deps.cache.get(key);
  if (cached) return cached;
  if (!deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };
  try {
    if (!deps.guides) return { status: 200, body: { guide: null }, maxAge: TTL.guide };
    let ttl = TTL.guide;
    const [own, apps] = await Promise.all([
      deps.guides(id),
      steamApps(id, deps).catch((err) => {
        deps.log?.('steam app failed', err);
        ttl = 600;
        return [];
      }),
    ]);
    let found = own;
    if (!found) {
      // The same game in another box (a remaster, a complete edition, a
      // port): its original's. A remake is another game.
      const [raw] = await queryGames(
        deps.fetch,
        deps.token,
        deps.clientId(),
        `fields game_type,version_parent,parent_game; where id = ${id};`,
      );
      const of = raw?.version_parent ?? (SAME_GAME.has(raw?.game_type as number) ? raw?.parent_game : null);
      if (typeof of === 'number') found = await deps.guides(of);
    }
    // Steam's list beside ours, in the game's own words; without it for a
    // little while, not all day.
    const pc = await steamList(apps, lang, found, deps).catch((err) => {
      deps.log?.('steam achievements failed', err);
      ttl = 600;
      return null;
    });
    // What Steam says in the language is said like that for the same ones of
    // ours; only the rest is translated.
    const spoken = pc && !pc.english ? pc.feats : [];
    let told: Guide | null = found && shown(found);
    if (found && tr) {
      const have = new Set(spoken.filter((f) => f.d).map((f) => f.id));
      const rest: Guide = { ...found, ...(found.feats ? { feats: found.feats.filter((f) => !have.has(f.id)) } : {}) };
      const { guide, whole } = await tellIn(rest, lang, (texts, to) => tr.translateList(texts, to));
      const of = new Map((guide.feats ?? []).map((f) => [f.id, f]));
      told = {
        ...guide,
        ...(found.feats ? { feats: inSteamWords(found.feats.map((f) => of.get(f.id) ?? f), spoken) } : {}),
      };
      // Something still in English: try again before long.
      if (!whole) ttl = 600;
    }
    if (pc) {
      let steam = pc.feats;
      if (pc.english && tr) {
        // A hidden one may have no words.
        const said = [...new Set(steam.map((f) => f.d).filter(Boolean))];
        const words = said.length ? await tr.translateList(said, lang) : [];
        if (!words) ttl = 600;
        const of = new Map(said.map((d, i) => [d, words?.[i] ?? d]));
        steam = steam.map((f) => ({ ...f, d: of.get(f.d) ?? f.d }));
      }
      // One hidden without its words: ours may have them.
      const ours = new Map((told?.feats ?? []).map((f) => [f.id, f.d]));
      told = { ...told, steam: steam.map((f) => (f.d ? f : { ...f, d: ours.get(f.id) ?? '' })) };
    }
    const out: IgdbResponse = { status: 200, body: { guide: told }, maxAge: ttl };
    deps.cache.set(key, out, ttl);
    return out;
  } catch (err) {
    deps.log?.('guide failed', err);
    return { status: 502, body: { error: 'igdb' }, maxAge: 0 };
  }
}

/** The list of the first of [apps] that has one. */
async function steamList(apps: number[], lang: string, guide: Guide | null, deps: IgdbDeps) {
  for (const app of apps) {
    const list = await steamFeats(deps.fetch, app, lang, guide);
    if (list.feats.length > 0) return list;
  }
  return null;
}

/** The Steam pages of the game [id]: seldom more than one, and then the
 * first with achievements counts. */
async function steamApps(id: number, deps: IgdbDeps): Promise<number[]> {
  const rows = await queryGames(
    deps.fetch,
    deps.token,
    deps.clientId(),
    `fields uid; where external_game_source = 1 & game = ${id}; limit 5;`,
    'external_games',
  );
  return [...new Set(rows.map((r) => Number(r.uid)).filter((n) => Number.isSafeInteger(n) && n > 0))].slice(0, 2);
}

/** IGDB's kinds of a game that is another one again: remaster, expanded, port. */
const SAME_GAME = new Set([9, 10, 11]);

async function count(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  const f = parseBrowse({ ...req.query, offset: '0' });
  if (!f || f.q) return { status: 400, body: { error: 'filters' }, maxAge: 0 };
  return answer(req, deps, `n1:${browseKey(f)}`, TTL.browse, async (run) => {
    const ids = await keywordsFor(f, run);
    const now = (deps.now ?? Date.now)() / 1000;
    const short = f.short ? [...(await shortTimes(now, run)).keys()] : [];
    const [row] = await run(countQuery(f, ids, now, short), 'games/count');
    if (typeof row?.count !== 'number') throw new Error('igdb: no count');
    return { total: row.count };
  });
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
    const ids = await keywordsFor(f, run);
    const now = (deps.now ?? Date.now)() / 1000;
    const times = f.short ? await shortTimes(now, run) : new Map<number, TimeToBeat>();
    const short = [...times.keys()];
    const page = async (g: typeof f, more = false) => {
      const body = browseQuery(g, ids, now, null, short);
      const asked = Number(/limit (\d+);/.exec(body)![1]);
      const found = await run(body);
      const wide = more
        ? await widen(
            g.q,
            found,
            deps,
            (only) => run(browseQuery(g, ids, now, only, short)),
            // With filters, a name holding the words may well not fit them.
            async () => (plain ? run(containsQuery(g.q)) : []),
          )
        : null;
      const ranked = wide?.rows ?? (g.q && g.sort === 'relevance' ? rankSearch(found, g.q) : found);
      // A port of this era may come from a game of another: that one isn't
      // what was asked for, and the port stays as it is.
      const rows = await unport(ranked, (originals) =>
        run(
          g.era
            ? browseQuery({ ...g, families: [], genre: null, occasion: null, short: false }, ids, now, originals)
            : idsQuery(originals, originals.length),
        ),
      );
      return {
        games: sortPage(
          rows
            .map(toResult)
            .filter((x): x is GameResult => x !== null)
            // How long each takes, said with it.
            .map((x) => (times.has(x.id) ? { ...x, timeToBeat: times.get(x.id)! } : x)),
          g.sort,
        ),
        next: found.length >= asked && g.offset + asked <= 480 ? g.offset + asked : null,
        meant: wide?.meant ?? null,
        soon: wide?.soon ?? false,
      };
    };
    const plain = f.families.length === 0 && !f.genre && !f.era && !f.occasion && !f.short;
    // Words, on the first page: what IGDB misses of them too.
    let { games, next, meant, soon } = await page(f, f.q !== '' && f.offset === 0);
    let corrected: string | null = null;
    let ttl = TTL.browse;
    if (soon) ttl = SOON;
    // Words that found nothing like them: perhaps a typo.
    if (meant) {
      const again = await page({ ...f, q: cleanSearch(meant).toLowerCase() });
      games = mergeById(again.games, games);
      // One page: the next ones would be of the words as typed.
      next = null;
      corrected = meant;
    }
    const out: IgdbResponse = {
      status: 200,
      // The occasion said back: the app knows by it that it was understood.
      body: {
        results: games,
        next,
        ...(corrected ? { corrected } : {}),
        ...(f.occasion ? { occasion: f.occasion } : {}),
        ...(f.short ? { length: 'short' } : {}),
        // Without the known games: the app doesn't keep it either.
        ...(soon ? { soon } : {}),
      },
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
