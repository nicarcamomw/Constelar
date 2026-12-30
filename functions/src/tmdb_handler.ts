import { TtlCache } from './cache.js';
import type { Fetch } from './igdb.js';
import {
  type Kind,
  type MovieResult,
  type Person,
  genreIds,
  minutesOf,
  omdbRating,
  tmdbGet,
  tmdbLanguage,
  toCredits,
  toDetails,
  toEpisodes,
  toMovie,
  toPerson,
  toStreaming,
  toWatch,
  watchRegion,
} from './tmdb.js';
import { isSaga, sagaMovies } from './sagas.js';
import type { Limiter } from './rate_limit.js';
import { numeralTwin } from './browse.js';
import { companiesNamed, companyIdsOf, STUDIOS, type Studios } from './studios.js';
import { basedOnGame, gameNames, MAX_SHOWN, MIN_VOTES, searchNames, titleTier } from './adaptations.js';
import { correct, Dictionary, fitOf, found, keyPhrase, type Known, matches, relevance, saysEnough } from './fuzzy.js';
import { keywordIdsOf, keywordNamed, type Occasion, OCCASION_MOVIES } from './occasion.js';
import {
  browseKinds,
  SHORT,
  discoverParams,
  fits,
  movieBrowseKey,
  parseMovieBrowse,
  SEARCH_CHUNK,
  sortSearched,
  toStreamers,
} from './tmdb_browse.js';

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
  imdb?: { get(imdbId: string): Promise<ImdbRating>; /** How many titles it has: 0 until it's read. */ readonly size?: number };
  /** OMDb's key, the fallback for titles the dataset lacks; empty or "-"
   * when not wanted. */
  omdbKey: () => string;
  cache: TtlCache<TmdbResponse>;
  /** IMDb ratings by id: OMDb's free tier is 1,000 requests a day. */
  imdbCache: TtlCache<ImdbRating>;
  limiter: Limiter;
  log?: (msg: string, err: unknown) => void;
  now?: () => number;
  /** The titles searches are corrected to, by language (tests give their own). */
  knownTitles?: (language: string) => Dictionary<KnownTitle>;
}

/** A known title, whole: it can join a search's answer as it is. */
interface KnownTitle extends Known {
  movie?: MovieResult;
}

/** How known a title is (its votes, and for what's new and has few, how
 * looked up it is), and TMDB's popularity: what its place in an answer
 * goes by, kept apart from what's sent to the app. */
const fame = new WeakMap<MovieResult, { votes: number; popularity: number }>();

/** [toMovie], its [fame] kept. */
function movieOf(raw: Record<string, unknown>, kind?: Kind): MovieResult | null {
  const m = toMovie(raw, kind);
  if (m) {
    const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : 0);
    const popularity = num(raw.popularity);
    fame.set(m, { votes: num(raw.vote_count) + 10 * popularity, popularity });
  }
  return m;
}

/** How long a search waits for the dictionary being built (once a day). */
const DICTIONARY_WAIT_MS = 2500;

/** How long one that already found something does. */
const DICTIONARY_GLANCE_MS = 400;

/** An answer given without the dictionary, in seconds: by then it has likely
 * been read, and the same search does better. */
const SOON = 5;

/** The best known titles that join a search's answer, at most. */
const MOST_KNOWN = 12;

/** How long /warm waits for it: answered before the despertador stops
 * waiting (10 s). */
const WARM_WAIT_MS = 8000;

/** One per language and instance, built on the first search that needs it. */
const knownTitles = new Map<string, Dictionary<KnownTitle>>();

function knownTitlesOf(language: string, deps: TmdbDeps): Dictionary<KnownTitle> {
  if (deps.knownTitles) return deps.knownTitles(language);
  let d = knownTitles.get(language);
  if (!d) {
    d = new Dictionary<KnownTitle>(async () => {
      // The most voted, 1,600 movies and 800 series, and the 100 of each
      // most looked up now (what's new has few votes), ten pages at a time.
      const pages = (kind: Kind, sort: string, n: number) =>
        Array.from({ length: n }, (_, i) => [kind, sort, i + 1] as const);
      const asks = [
        ...pages('movie', 'vote_count.desc', 80),
        ...pages('tv', 'vote_count.desc', 40),
        ...pages('movie', 'popularity.desc', 5),
        ...pages('tv', 'popularity.desc', 5),
      ];
      const out = new Map<string, KnownTitle>();
      for (let i = 0; i < asks.length; i += 10) {
        const bodies = await Promise.all(
          asks.slice(i, i + 10).map(([kind, sort, page]) =>
            tmdbGet(deps.fetch, deps.credential(), `/discover/${kind}`, {
              language,
              sort_by: sort,
              include_adult: 'false',
              page: String(page),
            }),
          ),
        );
        bodies.forEach((body, at) => {
          const kind = asks[i + at]![0];
          for (const r of Array.isArray(body.results) ? (body.results as Record<string, unknown>[]) : []) {
            const movie = movieOf(r, kind);
            if (!movie || out.has(`${kind}:${movie.id}`)) continue;
            out.set(`${kind}:${movie.id}`, {
              title: movie.title,
              original: movie.originalTitle,
              votes: fame.get(movie)!.votes,
              movie,
            });
          }
        });
      }
      return [...out.values()];
    });
    knownTitles.set(language, d);
  }
  return d;
}

/** Forgets the dictionaries (tests). */
export function resetTmdbMemory(): void {
  knownTitles.clear();
}

const namesOf = (m: MovieResult) => [m.title, m.originalTitle];

/** [rows] by how well they fit [q] and how known they are, the most
 * relevant first. Those of [sure] TMDB found by the words themselves
 * (perhaps by another of their names): they stay, however they're called
 * here ("ataque a los titanes" is Attack on Titan). The others only if they
 * fit. */
function rankTitles(q: string, sure: MovieResult[], others: MovieResult[] = []): MovieResult[] {
  const kept = new Set(sure);
  const least = saysEnough(q) ? 0.5 : 0;
  return mergeTitles(sure, others)
    .flatMap((m, i) => {
      const own = fitOf(q, namesOf(m));
      const fit = kept.has(m) ? Math.max(own ?? least, least) : own;
      return fit === null ? [] : [{ m, i, at: relevance(fit, fame.get(m)?.votes ?? 0) }];
    })
    .sort((a, b) => b.at - a.at || a.i - b.i)
    .map((x) => x.m);
}

/**
 * What TMDB [first] found for [q], with what it misses: what [loose] finds
 * without the words that say little (TMDB wants them all there, and "los
 * guardianes de" isn't in "Guardianes de la Galaxia"), and the best known
 * titles that fit, typos forgiven. The most relevant first.
 *
 * [meant]: when nothing looks like what was typed, the known title it most
 * likely was. [soon]: the dictionary wasn't ready, worth asking again
 * before long.
 */
async function widen(
  q: string,
  first: MovieResult[],
  loose: MovieResult[],
  type: Kind | 'all',
  language: string,
  deps: TmdbDeps,
): Promise<{ results: MovieResult[]; meant: string | null; soon: boolean }> {
  const isFound = found(q, [...first, ...loose].flatMap(namesOf));
  const known = await knownTitlesOf(language, deps)
    .get(isFound ? DICTIONARY_GLANCE_MS : DICTIONARY_WAIT_MS)
    .catch(() => null);
  const near = matches(
    q,
    (known ?? []).filter((k) => type === 'all' || !k.movie || k.movie.kind === type),
    MOST_KNOWN,
  ).filter((n) => n.known.movie);
  // Half a title, nothing misspelled: nothing to correct.
  const half = near.some((n) => n.fit > 0);
  return {
    results: rankTitles(q, first, [...near.map((n) => n.known.movie!), ...loose]),
    meant: isFound || half || !known ? null : (correct(q, known)?.title ?? null),
    soon: !known,
  };
}

/** [first], then what of [then] it doesn't hold, each once. */
function mergeTitles(first: MovieResult[], then: MovieResult[]): MovieResult[] {
  const seen = new Set(first.map((m) => `${m.kind}:${m.id}`));
  const fresh = then.filter((m) => {
    const id = `${m.kind}:${m.id}`;
    return !seen.has(id) && seen.add(id);
  });
  return [...first, ...fresh];
}

const TTL = {
  search: 3600,
  movie: 86400,
  similar: 86400,
  saga: 86400,
  trending: 6 * 3600,
  imdb: 3 * 86400,
  person: 86400,
  discover: 6 * 3600,
  providers: 86400,
  browse: 3 * 3600,
  streamers: 86400,
  season: 6 * 3600,
  adaptations: 86400,
  /** Whether a title comes from a game hardly changes. */
  keywords: 7 * 86400,
  /** Details kept briefly when IMDb's rating didn't make it in time. */
  partial: 600,
};

/** How long a ficha waits for IMDb's rating before going without it. */
const IMDB_WAIT_MS = 1200;

/** TMDB serves 500 pages at most; nobody scrolls past 50. */
const MAX_PAGES = 50;

/**
 * GET /search?q=dune&lang=es[&type=movie|tv] → { results: MovieResult[], people?: Person[] }
 *     (people: only both kinds mixed, on the first page)
 *     (movies and series together, unless a type is asked)
 * GET /movie?id=438631&lang=es&region=CL → { movie: MovieDetails | null }
 *     (with IMDb's rating, and where to watch it in that country)
 * GET /tv?id=1396&lang=es&region=CL      → { movie: MovieDetails | null }
 *     (a series: the same, plus its seasons and episodes)
 * GET /similar?id=438631[&type=tv] → { results: MovieResult[] }  (TMDB's recommendations)
 * GET /saga?id=556&lang=es → { results: MovieResult[] }  (a saga's movies, by one of the ids a
 *     movie's details bring in `sagas`: as they came out, Marvel's with their phase)
 * GET /find?id=tt1160419          → { results: MovieResult[] }  (what IMDb knows by that id:
 *     one, or none; for the lists brought from IMDb)
 * GET /trending[?type=movie|tv]    → { results: MovieResult[] }  (this week)
 * GET /discover?genre=terror[&type=movie|tv] → { results: MovieResult[] }
 *     (a genre's most popular; both kinds mixed unless a type is asked)
 * GET /people[?q=zendaya]          → { people: Person[] }  (or the popular ones)
 * GET /person?id=505710            → { person: Person | null, results: Credit[] }
 *     (their titles, the most seen first, with the role in each)
 * GET /providers?items=movie:1,tv:2&region=CL → { providers: { "movie:1": Provider[] } }
 *     (where each streams, for the logos on posters)
 * GET /facts?items=movie:1,tv:2 → { facts: { "movie:1": { runtime: 86 }, "tv:2": { episodes: 62 } } }
 *     (a movie's length or a series' episodes, for the line under a poster in Buscar)
 * GET /browse?q=&type=all&genre=terror&era=2010s&length=short&sort=rating&min=7&provider=8&region=CL
 *     → { results: MovieResult[], page, totalPages, total? }  (Buscar with filters; with words a
 *       page is a few of TMDB's search pages, with what doesn't fit left out)
 * GET /streamers?region=CL → { providers: { id, name, logo }[] }  (the streaming services
 *     in that country, the biggest first, for the Plataforma filter)
 * GET /season?id=1396&n=2&lang=es → { episodes: EpisodeInfo[] }  (a season's episodes,
 *     each with its name, day and length)
 * GET /adaptations?names=Resident Evil 4|Resident Evil&lang=es → { results: MovieResult[] }
 *     (the movies and series made from a game: its name first, then its franchises; only
 *     what TMDB marks as based on a game and whose name truly matches, the closest first)
 *
 * Lists take &page=N and answer with page and totalPages too.
 */
export async function handleTmdb(req: TmdbRequest, deps: TmdbDeps): Promise<TmdbResponse> {
  if (req.method === 'OPTIONS') return { status: 204, body: '', maxAge: 0 };
  if (req.method !== 'GET') return { status: 405, body: { error: 'method' }, maxAge: 0 };

  const path = req.path.replace(/\/+$/, '') || '/';
  const limit = clamp(Number(req.query.limit ?? 20), 1, 30);
  const language = tmdbLanguage(req.query.lang);
  const get = (p: string, params: Record<string, string>) => tmdbGet(deps.fetch, deps.credential(), p, { language, ...params });
  // The despertador's: the dictionary of known titles in [language] is
  // built here, while it waits, not on the first search someone gets wrong.
  if (path === '/warm') {
    const known = await knownTitlesOf(language, deps).get(WARM_WAIT_MS);
    return { status: 200, body: { known: known?.length ?? 0 }, maxAge: 0 };
  }
  // movie, tv, or both (mixed lists say what each row is).
  const type: Kind | 'all' = req.query.type === 'movie' || req.query.type === 'tv' ? req.query.type : 'all';
  const page = clamp(Number(req.query.page ?? 1), 1, MAX_PAGES);
  const pages = (body: Record<string, unknown>) =>
    Math.min(MAX_PAGES, typeof body.total_pages === 'number' && body.total_pages > 0 ? body.total_pages : 1);
  // How many titles there are in all, for the app to say so.
  const totalOf = (body: Record<string, unknown>) =>
    typeof body.total_results === 'number' ? { total: body.total_results } : {};
  const list = async (p: string, params: Record<string, string>, kind?: Kind, withPeople = false) => {
    const body = await get(p, page > 1 ? { ...params, page: String(page) } : params);
    const results = Array.isArray(body.results) ? (body.results as Record<string, unknown>[]) : [];
    return {
      results: results
        .map((r) => movieOf(r, kind))
        .filter((m): m is MovieResult => m !== null)
        .slice(0, limit),
      // A mixed search also finds people ("nolan"): shown over the titles.
      ...(withPeople
        ? {
            people: results
              .filter((r) => r.media_type === 'person')
              .map(toPerson)
              .filter((x): x is Person => x !== null)
              .slice(0, 10),
          }
        : {}),
      page,
      totalPages: pages(body),
      ...totalOf(body),
    };
  };
  const details = (kind: Kind) => {
    const id = Number(req.query.id);
    if (!Number.isInteger(id) || id <= 0) return null;
    const region = watchRegion(req.query.region);
    return {
      key: `${kind === 'tv' ? 'v5' : 'm6'}:${language}:${region}:${id}`,
      run: async () => {
        const lang2 = language.slice(0, 2);
        const raw = await get(`/${kind}/${id}`, {
          append_to_response: 'credits,external_ids,watch/providers,videos,images,keywords',
          // Trailers and stills in the app's language, else English, else none.
          include_video_language: `${lang2},en`,
          include_image_language: `${lang2},en,null`,
        });
        const external = (raw.external_ids ?? {}) as Record<string, unknown>;
        const imdbId = typeof raw.imdb_id === 'string' ? raw.imdb_id : typeof external.imdb_id === 'string' ? external.imdb_id : null;
        // The ficha doesn't wait long for the rating: late, it goes without,
        // kept only a few minutes so the next ask has it (by then cached).
        let late = false;
        const imdb = imdbId
          ? await Promise.race([
              imdbFor(imdbId, deps),
              new Promise<null>((done) =>
                setTimeout(() => {
                  late = true;
                  done(null);
                }, IMDB_WAIT_MS).unref?.(),
              ),
            ])
          : null;
        // The same when IMDb's file couldn't be read: not known, rather than none.
        if (imdbId && imdb === null && (late || deps.imdb?.size === 0)) ttl = TTL.partial;
        return { movie: toDetails(raw, imdb, region, kind, language) };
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
      key = `s6:${language}:${limit}:${type}:${page}:${q}`;
      ttl = TTL.search;
      const search = (words: string) =>
        type === 'all'
          ? list('/search/multi', { query: words, include_adult: 'false' }, undefined, page === 1)
          : list(`/search/${type}`, { query: words, include_adult: 'false' }, type);
      run = async () => {
        if (page > 1) return search(q);
        // Its numbers the other way too ("rocky 2" and "Rocky II"): TMDB
        // takes them as different words.
        const twin = numeralTwin(q);
        const bare = keyPhrase(q);
        const also = (words: string | null) => (words ? search(words).catch(() => null) : null);
        const [first, other, loose] = await Promise.all([search(q), also(twin), also(bare)]);
        const extra = [...(other?.results ?? []), ...(loose?.results ?? [])];
        const { results, meant, soon } = await widen(q, first.results, extra, type, language, deps);
        if (soon) ttl = SOON;
        // Not cut to [limit]: what's left out wouldn't be on the next page.
        if (!meant) return { ...first, results, ...(soon ? { soon } : {}) };
        // Nothing like the words: perhaps a typo ("intersteler").
        const again = await search(meant);
        return {
          ...first,
          results: mergeTitles(rankTitles(meant, again.results), results),
          // One page: the next ones would be of the words as typed.
          totalPages: 1,
          corrected: meant,
        };
      };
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
    case '/saga': {
      const id = req.query.id ?? '';
      if (!isSaga(id)) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = `sg1:${language}:${id}`;
      ttl = TTL.saga;
      run = async () => {
        const { results, whole } = await sagaMovies(id, get);
        if (!whole) ttl = TTL.partial;
        return { results };
      };
      break;
    }
    case '/find': {
      const id = (req.query.id ?? '').trim();
      if (!/^tt\d{5,12}$/.test(id)) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = `fi1:${language}:${id}`;
      ttl = TTL.movie;
      run = async () => {
        const body = await get(`/find/${id}`, { external_source: 'imdb_id' });
        const of = (list: unknown, kind: Kind) =>
          (Array.isArray(list) ? (list as Record<string, unknown>[]) : []).map((r) => toMovie(r, kind));
        return {
          results: [...of(body.movie_results, 'movie'), ...of(body.tv_results, 'tv')].filter((m): m is MovieResult => m !== null).slice(0, 1),
        };
      };
      break;
    }
    case '/trending': {
      key = `t3:${language}:${limit}:${type}:${page}`;
      ttl = TTL.trending;
      run = () => (type === 'all' ? list('/trending/all/week', {}) : list(`/trending/${type}/week`, {}, type));
      break;
    }
    case '/discover': {
      const genre = (req.query.genre ?? '').trim();
      const ids = genreIds(genre);
      const kinds = (type === 'all' ? (['movie', 'tv'] as Kind[]) : [type]).filter((k) => ids[k].length > 0);
      if (kinds.length === 0) return { status: 400, body: { error: 'genre' }, maxAge: 0 };
      key = `d1:${language}:${limit}:${type}:${genre}:${page}`;
      ttl = TTL.discover;
      run = async () => {
        const lists = await Promise.all(
          kinds.map((k) =>
            list(
              `/discover/${k}`,
              {
                with_genres: ids[k].join('|'),
                sort_by: 'popularity.desc',
                'vote_count.gte': '40',
                include_adult: 'false',
              },
              k,
            ),
          ),
        );
        // Both kinds: one of each in turn, as popular as they come.
        const mixed: MovieResult[] = [];
        for (let i = 0; i < Math.max(...lists.map((l) => l.results.length)); i++) {
          for (const l of lists) if (l.results[i]) mixed.push(l.results[i]!);
        }
        const total = sumOf(lists.map((l) => (l as { total?: number }).total));
        return {
          results: mixed,
          page,
          totalPages: Math.max(...lists.map((l) => l.totalPages)),
          ...(total === null ? {} : { total }),
        };
      };
      break;
    }
    case '/people': {
      const q = (req.query.q ?? '').replace(/\s+/g, ' ').trim().toLowerCase().slice(0, 80);
      key = `p1:${language}:${page}:${q}`;
      ttl = q ? TTL.search : TTL.trending;
      run = async () => {
        const params: Record<string, string> = { include_adult: 'false' };
        if (q) params.query = q;
        if (page > 1) params.page = String(page);
        const body = await get(q ? '/search/person' : '/person/popular', params);
        const rows = Array.isArray(body.results) ? (body.results as Record<string, unknown>[]) : [];
        return {
          people: rows.map(toPerson).filter((p): p is Person => p !== null),
          page,
          totalPages: pages(body),
        };
      };
      break;
    }
    case '/person': {
      const id = Number(req.query.id);
      if (!Number.isInteger(id) || id <= 0) return { status: 400, body: { error: 'id' }, maxAge: 0 };
      key = `w1:${language}:${id}`;
      ttl = TTL.person;
      run = async () => {
        const raw = await get(`/person/${id}`, { append_to_response: 'combined_credits' });
        return { person: toPerson(raw), results: toCredits(raw) };
      };
      break;
    }
    case '/providers':
      return providersFor(req, deps);
    case '/facts':
      return factsFor(req, deps);
    case '/browse':
      return browse(req, deps, language);
    case '/season': {
      const id = Number(req.query.id);
      const n = Number(req.query.n);
      if (!Number.isInteger(id) || id <= 0 || !Number.isInteger(n) || n < 0 || n > 500) {
        return { status: 400, body: { error: 'id' }, maxAge: 0 };
      }
      key = `se1:${language}:${id}:${n}`;
      ttl = TTL.season;
      run = async () => ({ episodes: toEpisodes(await get(`/tv/${id}/season/${n}`, {})) });
      break;
    }
    case '/adaptations': {
      const names = (req.query.names ?? '')
        .split('|')
        .map((n) => n.replace(/\s+/g, ' ').trim().slice(0, 80))
        .filter((n) => n.length > 0)
        .slice(0, 6);
      const game = names.length > 0 ? gameNames(names[0]!, names.slice(1)) : null;
      const queries = game ? searchNames(game) : [];
      if (!game || queries.length === 0) return { status: 400, body: { error: 'names' }, maxAge: 0 };
      key = `ad1:${language}:${game.exact.join(',')}|${game.loose.join(',')}`;
      ttl = TTL.adaptations;
      run = async () => {
        const bodies = await Promise.all(queries.map((q) => get('/search/multi', { query: q, include_adult: 'false' })));
        const best = new Map<string, { movie: MovieResult; tier: number; popularity: number }>();
        for (const body of bodies) {
          for (const raw of Array.isArray(body.results) ? (body.results as Record<string, unknown>[]) : []) {
            const movie = toMovie(raw);
            if (!movie || !movie.poster) continue;
            if (typeof raw.vote_count !== 'number' || raw.vote_count < MIN_VOTES) continue;
            const tv = movie.kind === 'tv';
            const tier = titleTier([tv ? (raw.name as string) : (raw.title as string), tv ? (raw.original_name as string) : (raw.original_title as string)], game);
            if (tier === null) continue;
            const id = `${movie.kind}:${movie.id}`;
            const had = best.get(id);
            if (!had || tier < had.tier) {
              best.set(id, { movie, tier, popularity: typeof raw.popularity === 'number' ? raw.popularity : 0 });
            }
          }
        }
        // The closest first; only those TMDB says come from a game.
        const near = [...best.values()].sort((a, b) => a.tier - b.tier || b.popularity - a.popularity).slice(0, 10);
        const fromGame = await Promise.all(near.map((c) => comesFromGame(c.movie.kind, c.movie.id, deps)));
        // One not known now would be missing all day: asked again soon.
        if (fromGame.includes(null)) ttl = TTL.partial;
        return { results: near.filter((_, i) => fromGame[i]).slice(0, MAX_SHOWN).map((c) => c.movie) };
      };
      break;
    }
    case '/streamers': {
      const region = watchRegion(req.query.region);
      key = `sv1:${region}`;
      ttl = TTL.streamers;
      run = async () => ({
        providers: toStreamers(await get('/watch/providers/movie', { watch_region: region }), region),
      });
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

/** Where each of up to 24 titles streams, each remembered for a day. */
async function providersFor(req: TmdbRequest, deps: TmdbDeps): Promise<TmdbResponse> {
  const region = watchRegion(req.query.region);
  const items = (req.query.items ?? '')
    .split(',')
    .map((s) => /^(movie|tv):(\d{1,9})$/.exec(s.trim()))
    .filter((m): m is RegExpExecArray => m !== null)
    .slice(0, 24)
    .map((m) => ({ kind: m[1] as Kind, id: Number(m[2]) }));
  if (items.length === 0) return { status: 400, body: { error: 'items' }, maxAge: 0 };
  const missing = items.filter((i) => !deps.cache.get(`pv1:${region}:${i.kind}:${i.id}`));
  if (missing.length > 0 && !deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };
  const out: Record<string, unknown> = {};
  let maxAge = 3600;
  await Promise.all(
    items.map(async (i) => {
      const key = `pv1:${region}:${i.kind}:${i.id}`;
      const cached = deps.cache.get(key);
      if (cached) {
        out[`${i.kind}:${i.id}`] = cached.body;
        return;
      }
      try {
        const raw = await tmdbGet(deps.fetch, deps.credential(), `/${i.kind}/${i.id}/watch/providers`, {});
        const list = toStreaming(raw, region);
        deps.cache.set(key, { status: 200, body: list, maxAge: TTL.providers }, TTL.providers);
        out[`${i.kind}:${i.id}`] = list;
      } catch (err) {
        // Left out, and asked again soon: not an hour without its logos.
        maxAge = TTL.partial;
        deps.log?.('tmdb providers failed', err);
      }
    }),
  );
  return { status: 200, body: { providers: out }, maxAge };
}

/** A movie's length (minutes) or a series' episodes, of up to 24 titles,
 * each remembered for a day. Unknown ones are left out. */
async function factsFor(req: TmdbRequest, deps: TmdbDeps): Promise<TmdbResponse> {
  const items = (req.query.items ?? '')
    .split(',')
    .map((s) => /^(movie|tv):(\d{1,9})$/.exec(s.trim()))
    .filter((m): m is RegExpExecArray => m !== null)
    .slice(0, 24)
    .map((m) => ({ kind: m[1] as Kind, id: Number(m[2]) }));
  if (items.length === 0) return { status: 400, body: { error: 'items' }, maxAge: 0 };
  const missing = items.filter((i) => !deps.cache.get(`fa1:${i.kind}:${i.id}`));
  if (missing.length > 0 && !deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };
  const out: Record<string, unknown> = {};
  let maxAge = 3600;
  await Promise.all(
    items.map(async (i) => {
      const key = `fa1:${i.kind}:${i.id}`;
      const cached = deps.cache.get(key);
      if (cached) {
        out[`${i.kind}:${i.id}`] = cached.body;
        return;
      }
      try {
        const raw = await tmdbGet(deps.fetch, deps.credential(), `/${i.kind}/${i.id}`, {});
        const n = i.kind === 'tv' ? raw.number_of_episodes : raw.runtime;
        const fact = typeof n === 'number' && n > 0 ? (i.kind === 'tv' ? { episodes: n } : { runtime: n }) : {};
        deps.cache.set(key, { status: 200, body: fact, maxAge: TTL.movie }, TTL.movie);
        out[`${i.kind}:${i.id}`] = fact;
      } catch (err) {
        maxAge = TTL.partial;
        deps.log?.('tmdb facts failed', err);
      }
    }),
  );
  return { status: 200, body: { facts: out }, maxAge };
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

/** Whether TMDB marks a title as based on a game, remembered a week. Null
 * when it couldn't be asked. */
async function comesFromGame(kind: Kind, id: number, deps: TmdbDeps): Promise<boolean | null> {
  const key = `kw1:${kind}:${id}`;
  const cached = deps.cache.get(key);
  if (cached) return cached.body === true;
  try {
    const yes = basedOnGame(await tmdbGet(deps.fetch, deps.credential(), `/${kind}/${id}/keywords`, {}));
    deps.cache.set(key, { status: 200, body: yes, maxAge: TTL.keywords }, TTL.keywords);
    return yes;
  } catch (err) {
    deps.log?.('tmdb keywords failed', err);
    return null;
  }
}

function clamp(n: number, min: number, max: number): number {
  return Number.isFinite(n) ? Math.min(max, Math.max(min, Math.trunc(n))) : min;
}

/** Every service [kind]:[id] streams on in [region] (not only the three on posters), for a day. */
async function streamsOn(kind: Kind, id: number, region: string, deps: TmdbDeps): Promise<Set<string>> {
  const key = `pa1:${region}:${kind}:${id}`;
  const cached = deps.cache.get(key);
  if (cached) return new Set(cached.body as string[]);
  const raw = await tmdbGet(deps.fetch, deps.credential(), `/${kind}/${id}/watch/providers`, {});
  const w = toWatch(raw, region);
  const names = w ? [...w.stream, ...w.free].map((p) => p.name) : [];
  deps.cache.set(key, { status: 200, body: names, maxAge: TTL.providers }, TTL.providers);
  return new Set(names);
}

/**
 * TMDB's ids for [occasion]'s keywords, found by name and kept a week. One
 * that fails fails them all: half the words would leave half the titles
 * out, and that answer would be kept.
 */
async function occasionKeywords(occasion: Occasion, deps: TmdbDeps): Promise<number[]> {
  const key = `oc1:${occasion}`;
  const cached = deps.cache.get(key);
  if (cached) return cached.body as number[];
  const found = await Promise.all(
    OCCASION_MOVIES[occasion].map(async (name) =>
      keywordNamed(await tmdbGet(deps.fetch, deps.credential(), '/search/keyword', { query: name }), name),
    ),
  );
  const ids = found.filter((n): n is number => n !== null);
  // None at all isn't believed for a week.
  const ttl = ids.length ? TTL.keywords : TTL.partial;
  deps.cache.set(key, { status: 200, body: ids, maxAge: ttl }, ttl);
  return ids;
}

/**
 * TMDB's ids for a group of [studios], found by name and kept a week. None
 * if they can't be had: the titles are then those of any studio, for a
 * little while.
 */
async function studioCompanies(studios: Studios, deps: TmdbDeps): Promise<number[]> {
  const key = `st1:${studios}`;
  const cached = deps.cache.get(key);
  if (cached) return cached.body as number[];
  try {
    const found = await Promise.all(
      STUDIOS[studios].map(async (name) =>
        companiesNamed(await tmdbGet(deps.fetch, deps.credential(), '/search/company', { query: name }), name),
      ),
    );
    const ids = [...new Set(found.flat())];
    const ttl = ids.length ? TTL.keywords : TTL.partial;
    deps.cache.set(key, { status: 200, body: ids, maxAge: ttl }, ttl);
    return ids;
  } catch (err) {
    deps.log?.('tmdb companies failed', err);
    return [];
  }
}

/** The companies behind one title, kept a week (a search can't filter by them). */
async function companiesOf(kind: Kind, id: number, deps: TmdbDeps): Promise<number[]> {
  const key = `co1:${kind}:${id}`;
  const cached = deps.cache.get(key);
  if (cached) return cached.body as number[];
  const ids = companyIdsOf(await tmdbGet(deps.fetch, deps.credential(), `/${kind}/${id}`, {}));
  deps.cache.set(key, { status: 200, body: ids, maxAge: TTL.keywords }, TTL.keywords);
  return ids;
}

/** The keywords of one title, kept a week (a search can't filter by them). */
async function keywordsOf(kind: Kind, id: number, deps: TmdbDeps): Promise<number[]> {
  const key = `ki1:${kind}:${id}`;
  const cached = deps.cache.get(key);
  if (cached) return cached.body as number[];
  const ids = keywordIdsOf(await tmdbGet(deps.fetch, deps.credential(), `/${kind}/${id}/keywords`, {}));
  deps.cache.set(key, { status: 200, body: ids, maxAge: TTL.keywords }, TTL.keywords);
  return ids;
}

/** How many minutes a film, or an episode of a series, lasts (null: TMDB doesn't say), kept a week. */
async function lengthOf(kind: Kind, id: number, deps: TmdbDeps): Promise<number | null> {
  const key = `le1:${kind}:${id}`;
  const cached = deps.cache.get(key);
  if (cached) return cached.body as number | null;
  const minutes = minutesOf(await tmdbGet(deps.fetch, deps.credential(), `/${kind}/${id}`, {}), kind);
  deps.cache.set(key, { status: 200, body: minutes, maxAge: TTL.keywords }, TTL.keywords);
  return minutes;
}

/** The sum of [counts], or null if any is missing. */
function sumOf(counts: unknown[]): number | null {
  return counts.every((n): n is number => typeof n === 'number') ? counts.reduce((a, n) => a + n, 0) : null;
}

async function browse(req: TmdbRequest, deps: TmdbDeps, language: string, fix = true): Promise<TmdbResponse> {
  const f = parseMovieBrowse(req.query, MAX_PAGES);
  if (!f) return { status: 400, body: { error: 'filters' }, maxAge: 0 };
  const region = watchRegion(req.query.region);
  const key = movieBrowseKey(f, language, region);
  const cached = deps.cache.get(key);
  if (cached) return cached;
  if (!deps.limiter.allow(req.ip)) return { status: 429, body: { error: 'slow down' }, maxAge: 0 };
  const get = (p: string, params: Record<string, string>) => tmdbGet(deps.fetch, deps.credential(), p, { language, ...params });
  const now = new Date((deps.now ?? Date.now)());
  const totalOf = (body: Record<string, unknown>) =>
    typeof body.total_pages === 'number' && body.total_pages > 0 ? body.total_pages : 1;
  const rowsOf = (body: Record<string, unknown>) =>
    Array.isArray(body.results) ? (body.results as Record<string, unknown>[]) : [];
  try {
    const kinds = browseKinds(f);
    let results: MovieResult[] = [];
    let totalPages = 1;
    // How many titles in all; unknown for words, whose filters are applied here.
    let titles: number | null = null;
    let meant: string | null = null;
    let soon = false;
    // Some title couldn't be asked about, and was left out for it.
    let unsure = false;
    const known = <T>(ask: Promise<T>, none: T) =>
      ask.catch((err) => {
        unsure = true;
        deps.log?.('tmdb browse: a title failed', err);
        return none;
      });
    const festive = f.occasion ? await occasionKeywords(f.occasion, deps) : [];
    const makers = f.studios ? await studioCompanies(f.studios, deps) : [];
    if (kinds.length === 0 || (f.occasion && festive.length === 0)) {
      // A genre series don't have, asked for series only; or an occasion
      // TMDB has no word for.
    } else if (!f.q) {
      const lists = await Promise.all(
        kinds.map(async (k) => {
          const body = await get(`/discover/${k}`, discoverParams(f, k, region, now, festive, makers));
          return { total: totalOf(body), titles: body.total_results, rows: rowsOf(body).map((r) => toMovie(r, k)).filter((m): m is MovieResult => m !== null) };
        }),
      );
      // Both kinds: one of each in turn.
      for (let i = 0; i < Math.max(...lists.map((l) => l.rows.length)); i++) {
        for (const l of lists) if (l.rows[i]) results.push(l.rows[i]!);
      }
      totalPages = Math.min(MAX_PAGES, Math.max(...lists.map((l) => l.total)));
      titles = sumOf(lists.map((l) => l.titles));
    } else {
      const path = f.type === 'all' ? '/search/multi' : `/search/${f.type}`;
      const first = (f.page - 1) * SEARCH_CHUNK + 1;
      // What TMDB misses of the words, on the first page (see [widen]).
      const bare = f.page === 1 ? keyPhrase(f.q) : null;
      const [bodies, extra] = await Promise.all([
        Promise.all(
          Array.from({ length: SEARCH_CHUNK }, (_, i) =>
            get(path, { query: f.q, include_adult: 'false', ...(first + i > 1 ? { page: String(first + i) } : {}) }),
          ),
        ),
        bare ? get(path, { query: bare, include_adult: 'false' }).catch(() => null) : null,
      ]);
      const one = f.type === 'all' ? undefined : f.type;
      const total = Math.max(...bodies.map(totalOf));
      const seen = new Set<string>();
      for (const body of bodies) {
        for (const raw of rowsOf(body)) {
          const m = movieOf(raw, one);
          if (!m || seen.has(`${m.kind}:${m.id}`)) continue;
          seen.add(`${m.kind}:${m.id}`);
          results.push(m);
        }
      }
      if (f.page === 1) {
        const loose = extra ? rowsOf(extra).map((r) => movieOf(r, one)).filter((m): m is MovieResult => m !== null) : [];
        const wide = await widen(f.q, results, loose, f.type, language, deps);
        results = wide.results;
        soon = wide.soon;
        meant = wide.meant;
      }
      results = results.filter((m) => fits(m, f, now));
      if (f.provider) {
        const streamers = await streamersIn(region, deps, get);
        const ids = f.provider;
        const wanted = streamers.filter((s) => ids.includes(s.id)).map((s) => s.name);
        const on = await Promise.all(
          results.map((m) => known(streamsOn(m.kind, m.id, region, deps), new Set<string>())),
        );
        results = wanted.length ? results.filter((_, i) => wanted.some((w) => on[i]!.has(w))) : [];
      }
      if (f.occasion) {
        const on = await Promise.all(results.map((m) => known(keywordsOf(m.kind, m.id, deps), [])));
        results = results.filter((_, i) => on[i]!.some((k) => festive.includes(k)));
      }
      if (makers.length) {
        const by = await Promise.all(results.map((m) => known(companiesOf(m.kind, m.id, deps), [])));
        results = results.filter((_, i) => by[i]!.some((c) => makers.includes(c)));
      }
      if (f.short) {
        const lasts = await Promise.all(results.map((m) => known(lengthOf(m.kind, m.id, deps), null)));
        results = results.filter((m, i) => {
          const n = lasts[i];
          return n !== null && n! >= SHORT[m.kind].from && n! <= SHORT[m.kind].to;
        });
      }
      const popularity = new Map(results.map((m) => [`${m.kind}:${m.id}`, fame.get(m)?.popularity ?? 0]));
      results = sortSearched(results, f.sort, popularity);
      // Past the first page, a page left empty by the filters isn't the end.
      totalPages = Math.min(Math.floor(MAX_PAGES / SEARCH_CHUNK), Math.ceil(total / SEARCH_CHUNK));
    }
    let corrected: string | null = null;
    // An occasion no keyword was found for, studios not found, or a title
    // left out for not answering, are asked again soon.
    const missing = unsure || (f.occasion && festive.length === 0) || (f.studios && makers.length === 0);
    let ttl = soon ? SOON : missing ? TTL.partial : TTL.browse;
    // Words that found nothing like them, on the first page: perhaps a typo.
    if (fix && meant) {
      const again = await browse({ ...req, query: { ...req.query, q: meant, page: '1' } }, deps, language, false);
      if (again.status === 200) {
        results = mergeTitles((again.body as { results: MovieResult[] }).results, results);
        ttl = Math.min(ttl, again.maxAge);
        // One page: the next ones would be of the words as typed.
        totalPages = 1;
        corrected = meant;
      }
    }
    const out: TmdbResponse = {
      status: 200,
      // The occasion said back: the app knows by it that it was understood.
      body: {
        results,
        page: f.page,
        totalPages,
        ...(titles === null ? {} : { total: titles }),
        ...(corrected ? { corrected } : {}),
        ...(f.occasion ? { occasion: f.occasion } : {}),
        ...(f.short ? { length: 'short' } : {}),
        // Without the known titles: the app doesn't keep it either.
        ...(soon ? { soon } : {}),
      },
      maxAge: ttl,
    };
    deps.cache.set(key, out, ttl);
    return out;
  } catch (err) {
    deps.log?.('tmdb browse failed', err);
    return { status: 502, body: { error: 'upstream' }, maxAge: 0 };
  }
}

/** The services in [region] (cached a day, shared with /streamers). */
async function streamersIn(
  region: string,
  deps: TmdbDeps,
  get: (p: string, params: Record<string, string>) => Promise<Record<string, unknown>>,
) {
  const key = `sv1:${region}`;
  const cached = deps.cache.get(key);
  if (cached) return (cached.body as { providers: ReturnType<typeof toStreamers> }).providers;
  const providers = toStreamers(await get('/watch/providers/movie', { watch_region: region }), region);
  deps.cache.set(key, { status: 200, body: { providers }, maxAge: TTL.streamers }, TTL.streamers);
  return providers;
}
