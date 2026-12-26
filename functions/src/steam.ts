import { type Fetch, type GameResult, idsPageQuery, portOf, queryGames, toResult, type TwitchToken } from './igdb.js';
import type { Limiter } from './rate_limit.js';

/** One game of a Steam library, and which of IGDB's it is (null: unknown). */
export interface SteamGame {
  appId: number;
  name: string;
  /** Played, on every computer. */
  minutes: number;
  /** Seconds since 1970; null if never (or Steam doesn't say). */
  lastPlayed: number | null;
  game: GameResult | null;
}

export interface SteamDeps {
  fetch: Fetch;
  token: TwitchToken;
  clientId: () => string;
  /** Steam's Web API key; without it there's no Steam (docs/FIREBASE.md). */
  steamKey?: () => string;
  /** Each question is several to Steam and IGDB: fewer than searches. */
  steamLimiter?: Limiter;
  log?: (msg: string, err: unknown) => void;
}

export interface SteamAnswer {
  status: number;
  body: unknown;
  maxAge: number;
}

const API = 'https://api.steampowered.com';

/** The most games asked to IGDB: the most played come first. */
export const MAX_GAMES = 2000;

/** Who was meant: a profile's link, its number or its custom name. */
export function steamUser(typed: string): { id: string } | { name: string } | null {
  const t = typed.trim();
  const id = /(?:^|\/profiles\/)(7656119\d{10})(?:$|[/?#])/.exec(t);
  if (id) return { id: id[1] };
  const link = /steamcommunity\.com\/id\/([\w-]{2,64})(?:$|[/?#])/i.exec(t);
  if (link) return { name: link[1] };
  return /^[\w-]{2,64}$/.test(t) ? { name: t } : null;
}

/** Steam's ids to IGDB's games. Steam is the source number 1. */
export function steamIdsQuery(appIds: number[]): string {
  const uids = appIds.map((n) => `"${Math.trunc(n)}"`).join(',');
  return `fields uid,game; where external_game_source = 1 & uid = (${uids}); limit 500;`;
}

type Raw = Record<string, unknown>;

const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : 0);

function chunks<T>(all: T[], size: number): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < all.length; i += size) out.push(all.slice(i, i + size));
  return out;
}

const plain = (s: unknown) => (typeof s === 'string' ? s.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, '') : '');

/** The world [raw] belongs to, if it's an edition or a port of another. */
function originalOf(raw: Raw): number | null {
  const v = raw.version_parent as unknown;
  if (typeof v === 'number') return v;
  const id = (v as { id?: unknown } | null | undefined)?.id;
  return typeof id === 'number' ? id : portOf(raw);
}

/**
 * GET /steam              → { ready: boolean }  (whether this backend can ask Steam)
 * GET /steam?user=gabelogannewell
 *                         → { games: SteamGame[] }  (the most played first)
 *                         → { games: [], trouble: 'missing' | 'private' }  (no such profile, or
 *                            its games aren't public)
 *
 * Never kept, here or on the way: it's someone's library.
 */
export async function handleSteam(req: { query: Record<string, string>; ip: string }, deps: SteamDeps): Promise<SteamAnswer> {
  const answer = (status: number, body: unknown): SteamAnswer => ({ status, body, maxAge: 0 });
  const key = deps.steamKey?.().trim() ?? '';
  const typed = req.query.user;
  if (typed === undefined) return answer(200, { ready: key !== '' });
  if (!key) return answer(404, { error: 'steam' });
  const user = steamUser(typed.slice(0, 200));
  if (!user) return answer(200, { games: [], trouble: 'missing' });
  if (deps.steamLimiter && !deps.steamLimiter.allow(req.ip)) return answer(429, { error: 'slow down' });

  const ask = async (path: string, params: Record<string, string>): Promise<Raw> => {
    const res = await deps.fetch(`${API}/${path}/?${new URLSearchParams({ key, format: 'json', ...params })}`);
    // The status alone: the address holds the key.
    if (!res.ok) throw new Error(`steam ${path} ${res.status}`);
    return ((await res.json()) as { response?: Raw }).response ?? {};
  };

  try {
    let id = 'id' in user ? user.id : '';
    if ('name' in user) {
      const found = await ask('ISteamUser/ResolveVanityURL/v1', { vanityurl: user.name });
      if (found.success !== 1 || typeof found.steamid !== 'string') return answer(200, { games: [], trouble: 'missing' });
      id = found.steamid;
    }
    const owned = await ask('IPlayerService/GetOwnedGames/v1', {
      steamid: id,
      include_appinfo: '1',
      include_played_free_games: '1',
    });
    // A profile that hides its games answers with nothing, not even a count.
    if (!Array.isArray(owned.games)) {
      return answer(200, owned.game_count === 0 ? { games: [] } : { games: [], trouble: 'private' });
    }
    const games = (owned.games as Raw[])
      .filter((g) => typeof g?.appid === 'number' && typeof g.name === 'string')
      .map((g) => ({
        appId: g.appid as number,
        name: g.name as string,
        minutes: num(g.playtime_forever),
        lastPlayed: num(g.rtime_last_played) || null,
      }))
      .sort((a, b) => b.minutes - a.minutes || a.name.localeCompare(b.name))
      .slice(0, MAX_GAMES);
    const known = await onIgdb(games, deps);
    return answer(200, { games: games.map((g): SteamGame => ({ ...g, game: known.get(g.appId) ?? null })) });
  } catch (err) {
    deps.log?.('steam request failed', err);
    return answer(502, { error: 'upstream' });
  }
}

/** Which of IGDB's worlds each Steam game is; an edition or a port is its original. */
async function onIgdb(games: { appId: number; name: string }[], deps: SteamDeps): Promise<Map<number, GameResult>> {
  const run = (body: string, endpoint?: string) => queryGames(deps.fetch, deps.token, deps.clientId(), body, endpoint);
  const rowsOf = async (ids: number[]) => {
    const pages = await Promise.all(chunks([...new Set(ids)], 500).map((page) => run(idsPageQuery(page))));
    return new Map(pages.flat().map((r) => [r.id as number, r]));
  };
  // 250 at a time: a few have more than one line, and 500 is the most IGDB gives.
  const links = (
    await Promise.all(chunks(games.map((g) => g.appId), 250).map((page) => run(steamIdsQuery(page), 'external_games')))
  ).flat();
  const byApp = new Map<number, number[]>();
  for (const l of links) {
    const app = Number(l.uid);
    if (typeof l.game !== 'number' || !Number.isInteger(app)) continue;
    byApp.set(app, [...(byApp.get(app) ?? []), l.game]);
  }
  const rows = await rowsOf([...byApp.values()].flat());
  const missing = [...rows.values()].map(originalOf).filter((id): id is number => id !== null && !rows.has(id));
  if (missing.length > 0) for (const [id, r] of await rowsOf(missing)) rows.set(id, r);

  const out = new Map<number, GameResult>();
  for (const g of games) {
    const candidates = (byApp.get(g.appId) ?? []).flatMap((id) => {
      const raw = rows.get(id);
      if (!raw) return [];
      const original = originalOf(raw);
      const result = toResult((original !== null && rows.get(original)) || raw);
      return result ? [{ result, named: plain(raw.name) === plain(g.name) }] : [];
    });
    const best = candidates.find((c) => c.named) ?? candidates[0];
    // Its summary comes with its page: hundreds of them would weigh for nothing.
    if (best) out.set(g.appId, { ...best.result, summary: null });
  }
  return out;
}
