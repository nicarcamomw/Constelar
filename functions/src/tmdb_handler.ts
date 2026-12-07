import { TtlCache } from './cache.js';
import type { Fetch } from './igdb.js';
import { type Kind, type MovieResult, omdbRating, tmdbGet, tmdbLanguage, toDetails, toMovie, watchRegion } from './tmdb.js';
import { RateLimiter } from './rate_limit.js';

export interface TmdbRequest {
  method: string;
  /** /search, /movie, /tv, /similar or /trending */
  path: string;
  query: Record<string, string>;
  ip: string;
}

export interface TmdbResponse {
  status: number;
  body: unknown;
  /** Seconds the client (and CDN) may keep it. */
  maxAge: number;
}

export type ImdbRating = { rating: number | null; votes: number | null } | null;

export interface TmdbDeps {
  fetch: Fetch;
  /** TMDB's v4 read token or v3 API key. */
  credential: () => string;
  /** IMDb's own ratings (its daily dataset); first choice. */
  imdb?: { get(imdbId: string): Promise<ImdbRating> };
  /** OMDb's key, the fallback for titles the dataset lacks; empty or "-"
   * when not wanted. */
  omdbKey: () => string;
  cache: TtlCache<TmdbResponse>;
  /** IMDb ratings by id: OMDb's free tier is 1,000 requests a day. */
  imdbCache: TtlCache<ImdbRating>;
  limiter: RateLimiter;
  log?: (msg: string, err: unknown) => void;
}

const TTL = { search: 3600, movie: 86400, similar: 86400, trending: 6 * 3600, imdb: 3 * 86400 };

/**
 * GET /search?q=dune&lang=es[&type=movie|tv] → { results: MovieResult[] }
 *     (movies and series together, unless a type is asked)
 * GET /movie?id=438631&lang=es&region=CL → { movie: MovieDetails | null }
 *     (with IMDb's rating, and where to watch it in that country)
 * GET /tv?id=1396&lang=es&region=CL      → { movie: MovieDetails | null }
 *     (a series: the same, plus its seasons and episodes)
 * GET /similar?id=438631[&type=tv] → { results: MovieResult[] }  (TMDB's recommendations)
 * GET /trending[?type=movie|tv]    → { results: MovieResult[] }  (this week)
 */
export async function handleTmdb(req: TmdbRequest, deps: TmdbDeps): Promise<TmdbResponse> {
  if (req.method === 'OPTIONS') return { status: 204, body: '', maxAge: 0 };
  if (req.method !== 'GET') return { status: 405, body: { error: 'method' }, maxAge: 0 };

  const path = req.path.replace(/\/+$/, '') || '/';
  const limit = clamp(Number(req.query.limit ?? 20), 1, 30);
  const language = tmdbLanguage(req.query.lang);
  const get = (p: string, params: Record<string, string>) => tmdbGet(deps.fetch, deps.credential(), p, { language, ...params });
  // movie, tv, or both (mixed lists say what each row is).
  const type: Kind | 'all' = req.query.type === 'movie' || req.query.type === 'tv' ? req.query.type : 'all';
  const list = async (p: string, params: Record<string, string>, kind?: Kind) => {
    const body = await get(p, params);
    const results = Array.isArray(body.results) ? (body.results as Record<string, unknown>[]) : [];
    return {
      results: results
        .map((r) => toMovie(r, kind))
        .filter((m): m is MovieResult => m !== null)
        .slice(0, limit),
    };
  };
  const details = (kind: Kind) => {
    const id = Number(req.query.id);
    if (!Number.isInteger(id) || id <= 0) return null;
    const region = watchRegion(req.query.region);
    return {
      key: `${kind === 'tv' ? 'v1' : 'm2'}:${language}:${region}:${id}`,
      run: async () => {
        const raw = await get(`/${kind}/${id}`, { append_to_response: 'credits,external_ids,watch/providers' });
        const external = (raw.external_ids ?? {}) as Record<string, unknown>;
        const imdbId = typeof raw.imdb_id === 'string' ? raw.imdb_id : typeof external.imdb_id === 'string' ? external.imdb_id : null;
        const imdb = imdbId ? await imdbFor(imdbId, deps) : null;
        return { movie: toDetails(raw, imdb, region, kind) };
      },
    };
  };
  let key: string;
  let ttl: number;
  let run: () => Promise<unknown>;

  switch (path) {
    case '/search': {
      const q = (req.query.q ?? '').replace(/\s+/g, ' ').trim().toLowerCase().slice(0, 80);
      if (q.length < 2) return { status: 400, body: { error: 'q' }, maxAge: 0 };
      key = `s2:${language}:${limit}:${type}:${q}`;
      ttl = TTL.search;
      run = () =>
        type === 'all'
          ? list('/search/multi', { query: q, include_adult: 'false' })
          : list(`/search/${type}`, { query: q, include_adult: 'false' }, type);
      break;
    }
    case '/movie':
    case '/tv': {
      const d = details(path === '/tv' ? 'tv' : 'movie');
      if (!d) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = d.key;
      ttl = TTL.movie;
      run = d.run;
      break;
    }
    case '/similar': {
      const id = Number(req.query.id);
      if (!Number.isInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      const kind: Kind = type === 'tv' ? 'tv' : 'movie';
      key = `r2:${language}:${limit}:${kind}:${id}`;
      ttl = TTL.similar;
      run = () => list(`/${kind}/${id}/recommendations`, {}, kind);
      break;
    }
    case '/trending': {
      key = `t2:${language}:${limit}:${type}`;
      ttl = TTL.trending;
      run = () => (type === 'all' ? list('/trending/all/week', {}) : list(`/trending/${type}/week`, {}, type));
      break;
    }
    default:
      return { status: 404, body: { error: 'path' }, maxAge: 0 };
  }

  const cached = deps.cache.get(key);
  if (cached) return cached;
  if (!deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };

  try {
    const out: TmdbResponse = { status: 200, body: await run(), maxAge: ttl };
    deps.cache.set(key, out, ttl);
    return out;
  } catch (err) {
    deps.log?.('tmdb request failed', err);
    return { status: 502, body: { error: 'upstream' }, maxAge: 0 };
  }
}

/** IMDb's rating for [imdbId]: from IMDb's dataset, else OMDb (remembered
 * for days). Never fails the movie. */
async function imdbFor(imdbId: string, deps: TmdbDeps): Promise<ImdbRating> {
  if (deps.imdb) {
    try {
      const own = await deps.imdb.get(imdbId);
      if (own) return own;
    } catch (err) {
      deps.log?.('imdb dataset failed', err);
    }
  }
  const key = deps.omdbKey().trim();
  // Unset, or set to a placeholder such as "-": no IMDb rating.
  if (key.length < 4) return null;
  const cached = deps.imdbCache.get(imdbId);
  if (cached !== undefined) return cached;
  try {
    const rating = await omdbRating(deps.fetch, key, imdbId);
    deps.imdbCache.set(imdbId, rating, TTL.imdb);
    return rating;
  } catch (err) {
    deps.log?.('omdb request failed', err);
    return null;
  }
}

function clamp(n: number, min: number, max: number): number {
  return Number.isFinite(n) ? Math.min(max, Math.max(min, Math.trunc(n))) : min;
}
