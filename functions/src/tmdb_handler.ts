import { TtlCache } from './cache.js';
import type { Fetch } from './igdb.js';
import { type MovieResult, omdbRating, tmdbGet, tmdbLanguage, toDetails, toMovie, watchRegion } from './tmdb.js';
import { RateLimiter } from './rate_limit.js';

export interface TmdbRequest {
  method: string;
  /** /search, /movie, /similar or /trending */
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
 * GET /search?q=dune&lang=es   → { results: MovieResult[] }
 * GET /movie?id=438631&lang=es&region=CL → { movie: MovieDetails | null }
 *     (with IMDb's rating, and where to watch it in that country)
 * GET /similar?id=438631       → { results: MovieResult[] }  (TMDB's recommendations)
 * GET /trending                → { results: MovieResult[] }  (this week)
 */
export async function handleTmdb(req: TmdbRequest, deps: TmdbDeps): Promise<TmdbResponse> {
  if (req.method === 'OPTIONS') return { status: 204, body: '', maxAge: 0 };
  if (req.method !== 'GET') return { status: 405, body: { error: 'method' }, maxAge: 0 };

  const path = req.path.replace(/\/+$/, '') || '/';
  const limit = clamp(Number(req.query.limit ?? 20), 1, 30);
  const language = tmdbLanguage(req.query.lang);
  const get = (p: string, params: Record<string, string>) => tmdbGet(deps.fetch, deps.credential(), p, { language, ...params });
  const list = async (p: string, params: Record<string, string>) => {
    const body = await get(p, params);
    const results = Array.isArray(body.results) ? (body.results as Record<string, unknown>[]) : [];
    return {
      results: results
        .map(toMovie)
        .filter((m): m is MovieResult => m !== null)
        .slice(0, limit),
    };
  };
  let key: string;
  let ttl: number;
  let run: () => Promise<unknown>;

  switch (path) {
    case '/search': {
      const q = (req.query.q ?? '').replace(/\s+/g, ' ').trim().toLowerCase().slice(0, 80);
      if (q.length < 2) return { status: 400, body: { error: 'q' }, maxAge: 0 };
      key = `s1:${language}:${limit}:${q}`;
      ttl = TTL.search;
      run = () => list('/search/movie', { query: q, include_adult: 'false' });
      break;
    }
    case '/movie': {
      const id = Number(req.query.id);
      if (!Number.isInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      const region = watchRegion(req.query.region);
      key = `m2:${language}:${region}:${id}`;
      ttl = TTL.movie;
      run = async () => {
        const raw = await get(`/movie/${id}`, { append_to_response: 'credits,external_ids,watch/providers' });
        const imdbId = typeof raw.imdb_id === 'string' ? raw.imdb_id : null;
        const imdb = imdbId ? await imdbFor(imdbId, deps) : null;
        return { movie: toDetails(raw, imdb, region) };
      };
      break;
    }
    case '/similar': {
      const id = Number(req.query.id);
      if (!Number.isInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = `r1:${language}:${limit}:${id}`;
      ttl = TTL.similar;
      run = () => list(`/movie/${id}/recommendations`, {});
      break;
    }
    case '/trending': {
      key = `t1:${language}:${limit}`;
      ttl = TTL.trending;
      run = () => list('/trending/movie/week', {});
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
