import { type Occasion, parseOccasion } from './occasion.js';
import { parseStudios, type Studios } from './studios.js';
import { genreIds, type Kind, type MovieResult } from './tmdb.js';

/**
 * Sunny's Buscar with filters: era, order, a minimum rating, one streaming
 * service and a genre, with or without words.
 *
 * Without words it's TMDB's discover, which knows every filter. TMDB's
 * search knows none, so with words the handler searches a few pages and
 * leaves out here what doesn't fit, then orders what's left.
 */

export type Era = 'upcoming' | '2020s' | '2010s' | '2000s' | '1990s' | 'classic';
export type Sort = 'relevance' | 'popular' | 'rating' | 'newest';

export interface MovieBrowse {
  q: string;
  type: Kind | 'all';
  /** One of Sunny's genre keys (MovieGenres in the app). */
  genre: string | null;
  era: Era | null;
  /** A time of the year (Christmas, Halloween...): what belongs to it. */
  occasion: Occasion | null;
  /** Only what a group of studios made (Disney, Pixar and the like). */
  studios: Studios | null;
  /** Only what fits in an evening: a short film, a series of short episodes. */
  short: boolean;
  sort: Sort;
  /** The least TMDB average (0-10) a title needs. */
  min: number | null;
  /** TMDB watch provider ids (Netflix is 8): only what streams on any of them. */
  provider: number[] | null;
  page: number;
}

const ERAS = new Set<Era>(['upcoming', '2020s', '2010s', '2000s', '1990s', 'classic']);
const SORTS = new Set<Sort>(['relevance', 'popular', 'rating', 'newest']);

/** How many minutes a short film, or a series' episode, lasts: not a clip, not over it. */
export const SHORT: Record<Kind, { from: number; to: number }> = {
  movie: { from: 45, to: 100 },
  tv: { from: 5, to: 30 },
};

/** With words, each of the app's pages is this many of TMDB's. */
export const SEARCH_CHUNK = 2;

/** The request's filters, or null if something makes no sense. */
export function parseMovieBrowse(query: Record<string, string>, maxPages: number): MovieBrowse | null {
  const q = (query.q ?? '').replace(/\s+/g, ' ').trim().toLowerCase().slice(0, 80);
  if (q.length === 1) return null;
  const type = query.type === 'movie' || query.type === 'tv' ? query.type : 'all';
  const genre = query.genre?.trim() || null;
  if (genre !== null) {
    const ids = genreIds(genre);
    if (ids.movie.length === 0 && ids.tv.length === 0) return null;
  }
  const era = (query.era?.trim() || null) as Era | null;
  if (era !== null && !ERAS.has(era)) return null;
  const occasion = parseOccasion(query.occasion);
  if (occasion === undefined) return null;
  const studios = parseStudios(query.studios);
  if (studios === undefined) return null;
  if (query.length && query.length !== 'short') return null;
  const sort = (query.sort?.trim() || (q ? 'relevance' : 'popular')) as Sort;
  if (!SORTS.has(sort)) return null;
  const min = query.min ? Number(query.min) : null;
  if (min !== null && !(Number.isFinite(min) && min > 0 && min < 10)) return null;
  // One service, or several ("8|119"): any of them.
  const provider = query.provider
    ? [...new Set(query.provider.split('|').map(Number))].sort((a, b) => a - b)
    : null;
  if (provider !== null && (provider.length > 12 || !provider.every((p) => Number.isInteger(p) && p > 0))) return null;
  const page = Math.trunc(Number(query.page ?? 1));
  if (!Number.isFinite(page) || page < 1 || page > maxPages) return null;
  return { q, type, genre, era, occasion, studios, short: query.length === 'short', sort, min, provider, page };
}

export function movieBrowseKey(f: MovieBrowse, language: string, region: string): string {
  return [
    'bm5',
    language,
    f.provider ? region : '',
    f.q,
    f.type,
    f.genre ?? '',
    f.era ?? '',
    f.occasion ?? '',
    f.studios ?? '',
    f.short ? 'short' : '',
    f.sort,
    f.min ?? '',
    f.provider?.join('|') ?? '',
    f.page,
  ].join(':');
}

/** The kinds to ask for: both unless one is asked, and only those the genre exists in. */
export function browseKinds(f: MovieBrowse): Kind[] {
  const kinds: Kind[] = f.type === 'all' ? ['movie', 'tv'] : [f.type];
  if (!f.genre) return kinds;
  const ids = genreIds(f.genre);
  return kinds.filter((k) => ids[k].length > 0);
}

const day = (d: Date) => d.toISOString().slice(0, 10);

/** The first and last day of [era] ('YYYY-MM-DD'; null for open). */
export function eraDates(era: Era, now: Date): { from: string | null; to: string | null } {
  const tomorrow = new Date(now.getTime() + 86400000);
  switch (era) {
    case 'upcoming':
      return { from: day(tomorrow), to: null };
    case '2020s':
      return { from: '2020-01-01', to: '2029-12-31' };
    case '2010s':
      return { from: '2010-01-01', to: '2019-12-31' };
    case '2000s':
      return { from: '2000-01-01', to: '2009-12-31' };
    case '1990s':
      return { from: '1990-01-01', to: '1999-12-31' };
    case 'classic':
      return { from: null, to: '1989-12-31' };
  }
}

/** TMDB discover's parameters for one kind; [keywords] are the occasion's, [companies] the studios'. */
export function discoverParams(
  f: MovieBrowse,
  kind: Kind,
  region: string,
  now: Date,
  keywords: number[] = [],
  companies: number[] = [],
): Record<string, string> {
  const date = kind === 'tv' ? 'first_air_date' : 'primary_release_date';
  const p: Record<string, string> = { include_adult: 'false' };
  let votes = 40;
  if (keywords.length) p.with_keywords = keywords.join('|');
  if (companies.length) p.with_companies = companies.join('|');
  if (f.genre) p.with_genres = genreIds(f.genre)[kind].join('|');
  if (f.short) {
    p['with_runtime.gte'] = String(SHORT[kind].from);
    p['with_runtime.lte'] = String(SHORT[kind].to);
  }
  if (f.era) {
    const { from, to } = eraDates(f.era, now);
    if (from) p[`${date}.gte`] = from;
    if (to) p[`${date}.lte`] = to;
  }
  if (f.era === 'upcoming') {
    // Not out yet: nobody has voted. The most awaited first.
    votes = 0;
    p.sort_by = 'popularity.desc';
  } else {
    switch (f.sort) {
      case 'rating':
        votes = kind === 'tv' ? 150 : 300;
        p.sort_by = 'vote_average.desc';
        break;
      case 'newest':
        votes = 10;
        p.sort_by = `${date}.desc`;
        // Out already: an era that ends later stops today.
        if (!p[`${date}.lte`] || p[`${date}.lte`]! > day(now)) p[`${date}.lte`] = day(now);
        break;
      default:
        p.sort_by = 'popularity.desc';
    }
  }
  if (f.min !== null) {
    p['vote_average.gte'] = String(f.min);
    votes = Math.max(votes, 50);
  }
  if (votes > 0) p['vote_count.gte'] = String(votes);
  if (f.provider) {
    p.with_watch_providers = f.provider.join('|');
    p.watch_region = region;
    p.with_watch_monetization_types = 'flatrate|free|ads';
  }
  if (f.page > 1) p.page = String(f.page);
  return p;
}

/** Whether a searched title fits the filters a search can check by itself. */
export function fits(m: MovieResult, f: MovieBrowse, now: Date): boolean {
  if (f.genre && !m.genres.includes(f.genre)) return false;
  if (f.min !== null && (m.rating === null || m.rating < f.min * 10)) return false;
  if (f.era) {
    // Still to come: by its day, not its year (or with none yet).
    if (f.era === 'upcoming') return !m.releaseDate || m.releaseDate > day(now);
    const y = m.year;
    if (y === null) return false;
    const ok =
      f.era === 'classic' ? y < 1990 : y >= Number(f.era.slice(0, 4)) && y < Number(f.era.slice(0, 4)) + 10;
    if (!ok) return false;
  }
  return true;
}

/** Searched titles in the asked order; [popularity] is TMDB's, by title. */
export function sortSearched(rows: MovieResult[], sort: Sort, popularity: Map<string, number>): MovieResult[] {
  const by = (score: (m: MovieResult) => number) => [...rows].sort((a, b) => score(b) - score(a));
  switch (sort) {
    case 'rating':
      return by((m) => m.rating ?? -1);
    case 'newest':
      // By the day ('YYYY-MM-DD' sorts as written); with none, last.
      return [...rows].sort((a, b) => {
        const [x, y] = [a.releaseDate ?? '', b.releaseDate ?? ''];
        return x === y ? 0 : x < y ? 1 : -1;
      });
    case 'popular':
      return by((m) => popularity.get(`${m.kind}:${m.id}`) ?? 0);
    default:
      return rows;
  }
}

export interface Streamer {
  id: number;
  name: string;
  logo: string | null;
}

/** The streaming services TMDB knows in [region], the biggest first. */
export function toStreamers(raw: unknown, region: string, limit = 24): Streamer[] {
  const rows = (raw as { results?: unknown })?.results;
  if (!Array.isArray(rows)) return [];
  const rank = (p: Record<string, unknown>) => {
    const per = p.display_priorities as Record<string, unknown> | undefined;
    const n = per?.[region] ?? p.display_priority;
    return typeof n === 'number' ? n : 999;
  };
  return (rows as Record<string, unknown>[])
    .filter((p) => typeof p.provider_id === 'number' && typeof p.provider_name === 'string')
    .filter((p) => {
      const per = p.display_priorities as Record<string, unknown> | undefined;
      // Only those that are in this country.
      return !per || region in per;
    })
    .sort((a, b) => rank(a) - rank(b))
    .slice(0, limit)
    .map((p) => ({
      id: p.provider_id as number,
      name: (p.provider_name as string).trim(),
      logo: typeof p.logo_path === 'string' ? p.logo_path : null,
    }));
}
