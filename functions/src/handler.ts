import { TtlCache } from './cache.js';
import { type Fetch, type GameDetails, type GameResult, gameQuery, timeToBeatQuery, idsQuery, queryGames, searchQuery, similarIdsQuery, toDetails, toResult, trendingQuery, type TwitchToken } from './igdb.js';
import { browseKey, browseQuery, keywordIdsQuery, parseBrowse, sortPage } from './browse.js';
import { RateLimiter } from './rate_limit.js';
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

export interface IgdbDeps {
  fetch: Fetch;
  token: TwitchToken;
  clientId: () => string;
  cache: TtlCache<IgdbResponse>;
  limiter: RateLimiter;
  now?: () => number;
  log?: (msg: string, err: unknown) => void;
  /** Puts /game summaries in the asked language; without it they stay in English. */
  translator?: Translator;
}

const TTL = { search: 3600, game: 86400, similar: 86400, trending: 6 * 3600, browse: 3600 };

/**
 * GET /search?q=zelda&limit=20 → { results: GameResult[] }
 * GET /game?id=1942&lang=es   → { game: GameDetails | null }  (each platform's launch, screenshots,
 *                                videos, companies, modes, time to beat, and the summary and story
 *                                in [lang] when they can be translated)
 * GET /similar?id=1942&limit=12 → { results: GameResult[] }  (IGDB's similar games, in its order)
 * GET /trending?limit=20      → { results: GameResult[] }
 * GET /browse?q=&platforms=playstation,pc&genre=RPG&era=2010s&sort=rating&offset=0
 *                             → { results: GameResult[], next: number | null }  (search and explore
 *                                with filters, a page at a time; [next] is the next page's offset)
 */
export async function handleIgdb(req: IgdbRequest, deps: IgdbDeps): Promise<IgdbResponse> {
  if (req.method === 'OPTIONS') return { status: 204, body: '', maxAge: 0 };
  if (req.method !== 'GET') return { status: 405, body: { error: 'method' }, maxAge: 0 };

  const path = req.path.replace(/\/+$/, '') || '/';
  if (path === '/browse') return browse(req, deps);
  const limit = clamp(Number(req.query.limit ?? 20), 1, 30);
  let key: string;
  let ttl: number;
  let single = false;
  // Only /game translates; the lists keep IGDB's English.
  const lang = (req.query.lang ?? '').slice(0, 2).toLowerCase();
  const translateTo = deps.translator && TRANSLATED.has(lang) ? lang : null;
  const run = (body: string) => queryGames(deps.fetch, deps.token, deps.clientId(), body);
  let rows: () => Promise<Record<string, unknown>[]>;

  switch (path) {
    case '/search': {
      const q = (req.query.q ?? '').trim().toLowerCase();
      if (q.length < 2) return { status: 400, body: { error: 'q' }, maxAge: 0 };
      key = `s2:${limit}:${q}`;
      rows = () => run(searchQuery(q, limit));
      ttl = TTL.search;
      break;
    }
    case '/game': {
      const id = Number(req.query.id);
      if (!Number.isInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = `g7:${id}:${translateTo ?? 'en'}`;
      rows = async () => {
        // The game and how long it takes, at once; the time is optional.
        const [game, ttb] = await Promise.all([
          run(gameQuery(id)),
          queryGames(deps.fetch, deps.token, deps.clientId(), timeToBeatQuery(id), 'game_time_to_beats').catch((err) => {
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
      key = `r2:${limit}:${id}`;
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
    case '/trending': {
      key = `t2:${limit}`;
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
    const games = (await rows())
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
    const out: IgdbResponse = single
      ? { status: 200, body: { game: games[0] ?? null }, maxAge: ttl }
      : { status: 200, body: { results: games.slice(0, limit) }, maxAge: ttl };
    deps.cache.set(key, out, ttl);
    return out;
  } catch (err) {
    deps.log?.('igdb request failed', err);
    return { status: 502, body: { error: 'upstream' }, maxAge: 0 };
  }
}

function clamp(n: number, min: number, max: number): number {
  return Number.isFinite(n) ? Math.min(max, Math.max(min, Math.trunc(n))) : min;
}

/** The keyword ids some genres need (Metroidvania, Roguelike...), asked once per instance. */
let keywordIds: Promise<Map<string, number>> | null = null;

/** Forgets the keyword ids (tests). */
export function resetBrowseMemory(): void {
  keywordIds = null;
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
    if (f.genre) {
      keywordIds ??= run(keywordIdsQuery(), 'keywords').then((rows) => {
        const m = new Map<string, number>();
        for (const r of rows) if (typeof r.slug === 'string' && typeof r.id === 'number') m.set(r.slug, r.id);
        return m;
      });
      try {
        ids = await keywordIds;
      } catch (err) {
        keywordIds = null;
        deps.log?.('keyword ids failed', err);
      }
    }
    const now = (deps.now ?? Date.now)() / 1000;
    const body = browseQuery(f, ids, now);
    const asked = Number(/limit (\d+);/.exec(body)![1]);
    const rows = await run(body);
    const games = sortPage(
      rows.map(toResult).filter((g): g is GameResult => g !== null),
      f.sort,
    );
    const out: IgdbResponse = {
      status: 200,
      body: { results: games, next: rows.length >= asked && f.offset + asked <= 480 ? f.offset + asked : null },
      maxAge: TTL.browse,
    };
    deps.cache.set(key, out, TTL.browse);
    return out;
  } catch (err) {
    deps.log?.('igdb browse failed', err);
    return { status: 502, body: { error: 'upstream' }, maxAge: 0 };
  }
}
