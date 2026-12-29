/**
 * TMDB (and IMDb's rating through OMDb), seen through Sunny's eyes: the
 * requests, and the mapping from TMDB's movies onto what the app shows.
 * Genres travel as stable keys (accion, drama...) that the app names in
 * each language.
 */

import { basedOnGame } from './adaptations.js';
import type { Fetch } from './igdb.js';

/** A movie or a series. TMDB's ids overlap between the two. */
import { type SagaRef, sagasOf } from './sagas.js';

export type Kind = 'movie' | 'tv';

/** A movie or series as the app receives it in lists. */
export interface MovieResult {
  id: number;
  kind: Kind;
  title: string;
  /** The title in its own language, when it differs. */
  originalTitle: string | null;
  year: number | null;
  /** TMDB image path: https://image.tmdb.org/t/p/w342<path> */
  poster: string | null;
  backdrop: string | null;
  /** Sunny genre keys (MOVIE_GENRES), in TMDB's order. */
  genres: string[];
  /** 0..100, from TMDB's votes. */
  rating: number | null;
  summary: string | null;
  /** The day it came (or comes) out, YYYY-MM-DD: what's still to come shows it. */
  releaseDate: string | null;
}

export interface CastMember {
  /** TMDB's person id: their titles are a tap away. */
  id: number | null;
  name: string;
  character: string | null;
  photo: string | null;
}

/** A movie with everything /movie knows. */
export interface MovieDetails extends MovieResult {
  /** YYYY-MM-DD, if known. */
  releaseDate: string | null;
  /** Minutes. */
  runtime: number | null;
  tagline: string | null;
  directors: string[];
  /** The directors (a series: its creators), with their ids and photos. */
  makers: CastMember[];
  cast: CastMember[];
  /** tt1234567 */
  imdbId: string | null;
  /** 0..10 with one decimal, from OMDb; null without its key or a rating. */
  imdbRating: number | null;
  imdbVotes: number | null;
  /** Where to watch it in the asked country (JustWatch data, via TMDB). */
  watch: WatchProviders | null;
  /** Series only: how many seasons and episodes it has (so far). */
  seasons: number | null;
  episodes: number | null;
  /** Series only: the latest episode out, and the day the next one airs. */
  lastAired: AiredEpisode | null;
  nextAir: string | null;
  /** Series only: its seasons in order, specials left out. */
  seasonList: SeasonInfo[];
  /** Trailers and teasers on YouTube, the app's language first. */
  videos: MovieVideo[];
  /** TMDB paths of stills (backdrops), at most 12. */
  images: string[];
  /** TMDB says it's made from a game: Tsuki can show which. */
  basedOnGame: boolean;
  /** The sagas it's of, the closest first (none for series). */
  sagas: SagaRef[];
}

export interface MovieVideo {
  youtubeId: string;
  name: string | null;
}

/** One season of a series, as its details list it. */
export interface SeasonInfo {
  number: number;
  name: string | null;
  /** How many episodes it has (so far). */
  episodes: number;
  /** YYYY-MM-DD it began airing, if known. */
  airDate: string | null;
  poster: string | null;
}

/** One episode, as /season lists them. */
export interface EpisodeInfo {
  number: number;
  name: string | null;
  airDate: string | null;
  /** Minutes. */
  runtime: number | null;
  /** TMDB path of a still from it. */
  still: string | null;
  overview: string | null;
}

export interface AiredEpisode {
  /** YYYY-MM-DD */
  date: string;
  season: number | null;
  episode: number | null;
}

export interface Provider {
  name: string;
  /** TMDB image path of its logo. */
  logo: string | null;
}

/** Where a movie can be watched in one country. */
export interface WatchProviders {
  region: string;
  /** TMDB's page for it (links on to each service). */
  link: string | null;
  /** In a subscription (Netflix, Max...). */
  stream: Provider[];
  /** Free, with or without ads. */
  free: Provider[];
  rent: Provider[];
  buy: Provider[];
}

/** TMDB's movie genres by id → Sunny's keys. */
export const MOVIE_GENRES: Record<number, string> = {
  28: 'accion',
  12: 'aventura',
  16: 'animacion',
  35: 'comedia',
  80: 'crimen',
  99: 'documental',
  18: 'drama',
  10751: 'familia',
  14: 'fantasia',
  36: 'historia',
  27: 'terror',
  10402: 'musica',
  9648: 'misterio',
  10749: 'romance',
  878: 'cienciaFiccion',
  10770: 'telefilme',
  53: 'suspenso',
  10752: 'belica',
  37: 'western',
};

/** TMDB's series genres by id → Sunny's keys (some are two in one). */
export const TV_GENRES: Record<number, string[]> = {
  10759: ['accion', 'aventura'],
  16: ['animacion'],
  35: ['comedia'],
  80: ['crimen'],
  99: ['documental'],
  18: ['drama'],
  10751: ['familia'],
  10762: ['familia'],
  9648: ['misterio'],
  10763: ['documental'],
  10765: ['cienciaFiccion', 'fantasia'],
  10766: ['drama'],
  10768: ['belica'],
  37: ['western'],
};

/** The app's language → TMDB's. Latin American Spanish by default. */
export function tmdbLanguage(lang: string | undefined): string {
  switch ((lang ?? '').slice(0, 2).toLowerCase()) {
    case 'en':
      return 'en-US';
    case 'ja':
      return 'ja-JP';
    default:
      return 'es-MX';
  }
}

/** A TMDB credential: a v4 read token (a JWT) or a v3 API key. */
export function tmdbAuth(credential: string): { headers: Record<string, string>; param: string | null } {
  const c = credential.trim();
  return c.startsWith('eyJ')
    ? { headers: { Authorization: `Bearer ${c}`, Accept: 'application/json' }, param: null }
    : { headers: { Accept: 'application/json' }, param: c };
}

const TMDB = 'https://api.themoviedb.org/3';

export async function tmdbGet(
  fetch: Fetch,
  credential: string,
  path: string,
  params: Record<string, string>,
): Promise<Record<string, unknown>> {
  const auth = tmdbAuth(credential);
  const q = new URLSearchParams(params);
  if (auth.param) q.set('api_key', auth.param);
  const url = `${TMDB}${path}?${q.toString()}`;
  // A hiccup (too many at once, TMDB busy, a dropped connection) is asked
  // once more a moment later instead of failing the page.
  for (let attempt = 0; ; attempt++) {
    let res: Awaited<ReturnType<Fetch>>;
    try {
      res = await fetch(url, { headers: auth.headers });
    } catch (err) {
      if (attempt > 0) throw err;
      await new Promise<void>((r) => setTimeout(r, 300));
      continue;
    }
    if (res.status === 404) return {};
    if ((res.status === 429 || res.status >= 500) && attempt === 0) {
      await new Promise<void>((r) => setTimeout(r, 400));
      continue;
    }
    if (!res.ok) throw new Error(`tmdb ${res.status}`);
    return (await res.json()) as Record<string, unknown>;
  }
}

// ── Mapping ──

const str = (v: unknown): string | null => (typeof v === 'string' && v.trim() ? v.trim() : null);

function year(date: unknown): number | null {
  const m = typeof date === 'string' ? /^(\d{4})/.exec(date) : null;
  return m ? Number(m[1]) : null;
}

function genreKeys(raw: Record<string, unknown>, kind: Kind): string[] {
  const ids: unknown[] = Array.isArray(raw.genre_ids)
    ? raw.genre_ids
    : Array.isArray(raw.genres)
      ? (raw.genres as { id?: unknown }[]).map((g) => g?.id)
      : [];
  const out: string[] = [];
  for (const id of ids) {
    if (typeof id !== 'number') continue;
    const keys = kind === 'tv' ? (TV_GENRES[id] ?? (MOVIE_GENRES[id] ? [MOVIE_GENRES[id]!] : [])) : [MOVIE_GENRES[id]];
    for (const key of keys) if (key && !out.includes(key)) out.push(key);
  }
  return out;
}

/** A TMDB movie or series (by [kind], or by its media_type in mixed lists)
 * → what the app shows. Null for people, adult titles and broken rows. */
export function toMovie(raw: Record<string, unknown>, kind?: Kind): MovieResult | null {
  const k: Kind | null = kind ?? (raw.media_type === 'tv' ? 'tv' : raw.media_type === 'movie' || raw.media_type === undefined ? 'movie' : null);
  if (!k) return null;
  const id = raw.id;
  const title = str(k === 'tv' ? raw.name : raw.title);
  if (typeof id !== 'number' || !title) return null;
  if (raw.adult === true) return null;
  const original = str(k === 'tv' ? raw.original_name : raw.original_title);
  const votes = typeof raw.vote_count === 'number' ? raw.vote_count : 0;
  const avg = typeof raw.vote_average === 'number' ? raw.vote_average : null;
  return {
    id,
    kind: k,
    title,
    originalTitle: original && original !== title ? original : null,
    year: year(k === 'tv' ? raw.first_air_date : raw.release_date),
    poster: str(raw.poster_path),
    backdrop: str(raw.backdrop_path),
    genres: genreKeys(raw, k),
    // A handful of votes says nothing.
    rating: avg !== null && votes >= 5 ? Math.round(avg * 10) : null,
    summary: str(raw.overview),
    releaseDate: str(k === 'tv' ? raw.first_air_date : raw.release_date),
  };
}

/** The app's country (ISO 3166-1, two letters), or Chile's. */
export function watchRegion(region: string | undefined): string {
  const r = (region ?? '').trim().toUpperCase();
  return /^[A-Z]{2}$/.test(r) ? r : 'CL';
}

function providers(list: unknown): Provider[] {
  if (!Array.isArray(list)) return [];
  return (list as Record<string, unknown>[])
    .filter((p) => str(p?.provider_name))
    .sort((a, b) => Number(a.display_priority ?? 99) - Number(b.display_priority ?? 99))
    .slice(0, 8)
    .map((p) => ({ name: str(p.provider_name)!, logo: str(p.logo_path) }));
}

/** How many minutes a title of [/movie] or [/tv] lasts: the film, or one of its episodes. */
export function minutesOf(raw: Record<string, unknown>, kind: Kind): number | null {
  const each = Array.isArray(raw.episode_run_time) ? (raw.episode_run_time as unknown[]) : [];
  const last = (raw.last_episode_to_air ?? {}) as Record<string, unknown>;
  const n = kind === 'movie' ? raw.runtime : typeof each[0] === 'number' ? each[0] : last.runtime;
  return typeof n === 'number' && n > 0 ? n : null;
}

/** TMDB's watch/providers for [region], or null when it has none there. */
export function toWatch(raw: unknown, region: string): WatchProviders | null {
  const results = (raw as { results?: Record<string, Record<string, unknown>> } | undefined)?.results;
  const r = results?.[region];
  if (!r) return null;
  const out: WatchProviders = {
    region,
    link: str(r.link),
    stream: providers(r.flatrate),
    // Free, or free with ads: a service that is both, once.
    free: [...providers(r.free), ...providers(r.ads)].filter((p, i, all) => all.findIndex((o) => o.name === p.name) === i),
    rent: providers(r.rent),
    buy: providers(r.buy),
  };
  return out.stream.length + out.free.length + out.rent.length + out.buy.length > 0 ? out : null;
}

export function toDetails(
  raw: Record<string, unknown>,
  imdb: { rating: number | null; votes: number | null } | null,
  region = 'CL',
  kind: Kind = 'movie',
  language = 'es-MX',
): MovieDetails | null {
  const base = toMovie(raw, kind);
  if (!base) return null;
  const tv = kind === 'tv';
  const credits = (raw.credits ?? {}) as { crew?: unknown[]; cast?: unknown[] };
  const crew = Array.isArray(credits.crew) ? (credits.crew as Record<string, unknown>[]) : [];
  const cast = Array.isArray(credits.cast) ? (credits.cast as Record<string, unknown>[]) : [];
  const directors: string[] = [];
  const people: CastMember[] = [];
  // A series' "directors" are its creators.
  const makers = tv ? (Array.isArray(raw.created_by) ? (raw.created_by as Record<string, unknown>[]) : []) : crew.filter((c) => c?.job === 'Director');
  for (const c of makers) {
    const name = str(c?.name);
    if (name && !directors.includes(name)) {
      directors.push(name);
      people.push({ id: typeof c.id === 'number' ? c.id : null, name, character: null, photo: str(c.profile_path) });
    }
  }
  const count = (v: unknown) => (typeof v === 'number' && v > 0 ? v : null);
  const external = (raw.external_ids ?? {}) as Record<string, unknown>;
  const imdbId = str(raw.imdb_id) ?? str(external.imdb_id);
  return {
    ...base,
    releaseDate: str(tv ? raw.first_air_date : raw.release_date),
    runtime: minutesOf(raw, tv ? 'tv' : 'movie'),
    tagline: str(raw.tagline),
    directors,
    makers: people,
    cast: cast
      .filter((c) => str(c?.name))
      .sort((a, b) => Number(a.order ?? 99) - Number(b.order ?? 99))
      .slice(0, 8)
      .map((c) => ({ id: typeof c.id === 'number' ? c.id : null, name: str(c.name)!, character: str(c.character), photo: str(c.profile_path) })),
    imdbId: imdbId && /^tt\d+$/.test(imdbId) ? imdbId : null,
    imdbRating: imdb?.rating ?? null,
    imdbVotes: imdb?.votes ?? null,
    watch: toWatch(raw['watch/providers'], region),
    seasons: tv ? count(raw.number_of_seasons) : null,
    episodes: tv ? count(raw.number_of_episodes) : null,
    lastAired: tv ? toAired(raw.last_episode_to_air) : null,
    nextAir: tv ? toAired(raw.next_episode_to_air)?.date ?? null : null,
    seasonList: tv ? toSeasons(raw.seasons) : [],
    videos: toVideos(raw.videos, language.slice(0, 2)),
    images: toImages(raw.images),
    basedOnGame: basedOnGame(raw.keywords),
    sagas: tv ? [] : sagasOf(raw, language),
  };
}

/**
 * TMDB's videos → YouTube trailers and teasers: official ones first, in the
 * asked language first (TMDB lists them as asked), at most 6.
 */
export function toVideos(raw: unknown, lang2 = 'es'): MovieVideo[] {
  const list = ((raw ?? {}) as { results?: unknown }).results;
  if (!Array.isArray(list)) return [];
  const rank = (v: Record<string, unknown>) =>
    (v.type === 'Trailer' ? 0 : 2) + (v.official === true ? 0 : 1) + (v.iso_639_1 === lang2 ? 0 : 4);
  const seen = new Set<string>();
  return (list as Record<string, unknown>[])
    .filter((v) => v?.site === 'YouTube' && (v.type === 'Trailer' || v.type === 'Teaser'))
    .filter((v) => typeof v.key === 'string' && /^[A-Za-z0-9_-]{11}$/.test(v.key))
    .sort((a, b) => rank(a) - rank(b))
    .filter((v) => !seen.has(v.key as string) && seen.add(v.key as string))
    .slice(0, 6)
    .map((v) => ({ youtubeId: v.key as string, name: str(v.name) }));
}

/** TMDB's images → the backdrops' paths, the best voted first, at most 12. */
export function toImages(raw: unknown): string[] {
  const list = ((raw ?? {}) as { backdrops?: unknown }).backdrops;
  if (!Array.isArray(list)) return [];
  return [
    ...new Set(
      (list as Record<string, unknown>[])
        .filter((b) => typeof b?.file_path === 'string')
        .sort((a, b) => Number(b.vote_average ?? 0) - Number(a.vote_average ?? 0))
        .map((b) => b.file_path as string),
    ),
  ].slice(0, 12);
}

/** One of TMDB's episode summaries → its air day and number, or null. */
const day = (v: unknown) => {
  const d = str(v);
  return d && /^\d{4}-\d{2}-\d{2}$/.test(d) ? d : null;
};

/** A series' seasons in order: the specials (season 0) and empty ones out. */
export function toSeasons(raw: unknown): SeasonInfo[] {
  if (!Array.isArray(raw)) return [];
  return (raw as Record<string, unknown>[])
    .filter((x) => typeof x?.season_number === 'number' && x.season_number > 0)
    .filter((x) => typeof x.episode_count === 'number' && x.episode_count > 0)
    .map((x) => ({
      number: x.season_number as number,
      name: str(x.name),
      episodes: x.episode_count as number,
      airDate: day(x.air_date),
      poster: str(x.poster_path),
    }))
    .sort((a, b) => a.number - b.number);
}

/** A season's episodes in order, each with its name, day and length. */
export function toEpisodes(raw: unknown): EpisodeInfo[] {
  const list = ((raw ?? {}) as { episodes?: unknown }).episodes;
  if (!Array.isArray(list)) return [];
  return (list as Record<string, unknown>[])
    .filter((e) => typeof e?.episode_number === 'number' && e.episode_number > 0)
    .map((e) => ({
      number: e.episode_number as number,
      name: str(e.name),
      airDate: day(e.air_date),
      runtime: typeof e.runtime === 'number' && e.runtime > 0 ? e.runtime : null,
      still: str(e.still_path),
      overview: str(e.overview),
    }))
    .sort((a, b) => a.number - b.number);
}

export function toAired(raw: unknown): AiredEpisode | null {
  if (!raw || typeof raw !== 'object') return null;
  const e = raw as Record<string, unknown>;
  const date = str(e.air_date);
  if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date)) return null;
  const n = (v: unknown) => (typeof v === 'number' && v >= 0 ? v : null);
  return { date, season: n(e.season_number), episode: n(e.episode_number) };
}

/** OMDb's answer for one IMDb id → its rating and votes, or null. */
export function toImdb(raw: Record<string, unknown>): { rating: number | null; votes: number | null } | null {
  if (raw.Response === 'False') return null;
  const rating = Number(raw.imdbRating);
  const votes = Number(String(raw.imdbVotes ?? '').replace(/,/g, ''));
  return {
    rating: Number.isFinite(rating) && rating > 0 ? Math.round(rating * 10) / 10 : null,
    votes: Number.isFinite(votes) && votes > 0 ? votes : null,
  };
}

export async function omdbRating(
  fetch: Fetch,
  key: string,
  imdbId: string,
): Promise<{ rating: number | null; votes: number | null } | null> {
  const q = new URLSearchParams({ i: imdbId, apikey: key.trim() });
  const res = await fetch(`https://www.omdbapi.com/?${q.toString()}`);
  if (!res.ok) throw new Error(`omdb ${res.status}`);
  return toImdb((await res.json()) as Record<string, unknown>);
}

// ── People, genres to explore, platforms ──

/** An actor, actress, director... as the app receives them. */
export interface Person {
  id: number;
  name: string;
  /** TMDB image path of their photo. */
  photo: string | null;
  /** What they're known for: acting, directing, writing... (lowercase). */
  department: string | null;
  /** Titles they're known for, the most known first. */
  knownFor: string[];
}

/** A title in someone's work, with what they did in it. */
export interface Credit extends MovieResult {
  /** The character played, or the job (Director, Screenplay...). */
  role: string | null;
}

/** TMDB's person row → what the app shows; null for broken rows. */
export function toPerson(raw: Record<string, unknown>): Person | null {
  const id = raw.id;
  const name = str(raw.name);
  if (typeof id !== 'number' || !name || raw.adult === true) return null;
  const known = Array.isArray(raw.known_for) ? (raw.known_for as Record<string, unknown>[]) : [];
  return {
    id,
    name,
    photo: str(raw.profile_path),
    department: str(raw.known_for_department)?.toLowerCase() ?? null,
    knownFor: known
      .map((k) => str(k?.title) ?? str(k?.name))
      .filter((t): t is string => t !== null)
      .slice(0, 3),
  };
}

const JOBS = ['Director', 'Creator', 'Screenplay', 'Writer', 'Story', 'Novel', 'Original Music Composer', 'Director of Photography', 'Editor', 'Producer', 'Executive Producer'];

/** How much a job says of someone's part in a title (lower, more). */
function jobRank(job: string | null): number {
  const i = job ? JOBS.indexOf(job) : -1;
  return i === -1 ? JOBS.length : i;
}

/** Talk shows and news: someone appearing as themselves isn't their work. */
const NOT_WORK = new Set([10767, 10763]);

/** A person's combined credits → their titles, the most seen first, each
 * once (the role they're best known by in it). */
export function toCredits(raw: Record<string, unknown>, limit = 60): Credit[] {
  const credits = (raw.combined_credits ?? {}) as { cast?: unknown[]; crew?: unknown[] };
  const rows = [
    ...(Array.isArray(credits.cast) ? (credits.cast as Record<string, unknown>[]) : []).map((c) => ({ c, role: str(c.character) })),
    // The job someone is known by in a title first: directing it over
    // producing it.
    ...(Array.isArray(credits.crew) ? (credits.crew as Record<string, unknown>[]) : [])
      .map((c) => ({ c, role: str(c.job) }))
      .sort((a, b) => jobRank(a.role) - jobRank(b.role)),
  ];
  const seen = new Map<string, { credit: Credit; votes: number }>();
  for (const { c, role } of rows) {
    const ids = Array.isArray(c.genre_ids) ? (c.genre_ids as unknown[]) : [];
    if (ids.some((g) => typeof g === 'number' && NOT_WORK.has(g))) continue;
    const kind: Kind | null = c.media_type === 'tv' ? 'tv' : c.media_type === 'movie' ? 'movie' : null;
    if (!kind) continue;
    const m = toMovie(c, kind);
    if (!m) continue;
    const key = `${kind}:${m.id}`;
    if (seen.has(key)) continue;
    seen.set(key, { credit: { ...m, role }, votes: typeof c.vote_count === 'number' ? c.vote_count : 0 });
  }
  return [...seen.values()]
    .sort((a, b) => b.votes - a.votes)
    .slice(0, limit)
    .map((v) => v.credit);
}

/** TMDB's ids for one of Sunny's genres: movies' and series' (a series
 * genre can be two of Sunny's in one). Empty where TMDB has none. */
export function genreIds(key: string): { movie: number[]; tv: number[] } {
  return {
    movie: Object.entries(MOVIE_GENRES)
      .filter(([, k]) => k === key)
      .map(([id]) => Number(id)),
    tv: Object.entries(TV_GENRES)
      // News is no documentary to explore.
      .filter(([id, ks]) => ks.includes(key) && !NOT_WORK.has(Number(id)))
      .map(([id]) => Number(id)),
  };
}

/** Where a title streams in [region]: subscription first, then free; at
 * most three, in TMDB's order. Logos are TMDB's own (kept current there). */
export function toStreaming(raw: unknown, region: string): Provider[] {
  const w = toWatch(raw, region);
  if (!w) return [];
  const out: Provider[] = [];
  for (const p of [...w.stream, ...w.free]) {
    if (!out.some((o) => o.name === p.name)) out.push(p);
  }
  return out.slice(0, 3);
}
