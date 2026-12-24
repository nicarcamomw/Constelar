import { cleanSearch } from './igdb.js';
import { type Occasion, OCCASION_SLUGS, occasionWhere, parseOccasion } from './occasion.js';

/**
 * /browse: searching and exploring IGDB with filters, a page at a time.
 *
 * Filters speak Constelar's words (console families, the catalog's
 * genres, eras) and become IGDB ids here, so the app never needs them.
 */

export type Family = 'playstation' | 'xbox' | 'nintendo' | 'pc' | 'mobile' | 'retro';
export type Era = 'upcoming' | '2020s' | '2010s' | '2000s' | '1990s' | 'classic';
export type Sort = 'relevance' | 'popular' | 'rating' | 'newest';

export interface BrowseFilters {
  /** Words to search, or '' to explore with filters alone. */
  q: string;
  families: Family[];
  /** One of the catalog's genres ("RPG", "Metroidvania"...). */
  genre: string | null;
  era: Era | null;
  /** A time of the year (Christmas, Halloween...): what belongs to it. */
  occasion: Occasion | null;
  sort: Sort;
  offset: number;
  limit: number;
}

/** IGDB platform ids of each console family. */
export const FAMILY_PLATFORMS: Record<Family, number[]> = {
  playstation: [167, 48], // PS5, PS4
  xbox: [169, 49], // Series X|S, One
  nintendo: [508, 130], // Switch 2, Switch
  pc: [6, 14, 3], // Windows, Mac, Linux
  mobile: [34, 39], // Android, iOS
  // PS1-3, PSP, Vita, Xbox, 360, NES, SNES, N64, GameCube, Wii, Wii U,
  // Game Boy (+Color, Advance), DS, 3DS, Mega Drive, Saturn, Dreamcast, arcade.
  retro: [7, 8, 9, 38, 46, 11, 12, 18, 19, 4, 21, 5, 41, 33, 22, 24, 20, 37, 29, 32, 23, 52],
};

/** What each catalog genre is in IGDB: any of its genres, themes or keywords. */
export const GENRE_IDS: Record<string, { genres?: number[]; themes?: number[]; keywords?: string[] }> = {
  Acción: { themes: [1], genres: [25, 33] },
  Aventura: { genres: [31, 2] },
  RPG: { genres: [12] },
  Metroidvania: { keywords: ['metroidvania'] },
  Soulslike: { keywords: ['soulslike', 'souls-like'] },
  Plataformas: { genres: [8] },
  Shooter: { genres: [5] },
  Terror: { themes: [19, 21] },
  Roguelike: { keywords: ['roguelike', 'roguelite', 'rogue-lite', 'rogue-like'] },
  Estrategia: { genres: [11, 15, 16, 24, 35], themes: [41] },
  Puzzle: { genres: [9] },
  Lucha: { genres: [4] },
  Carreras: { genres: [10] },
  Deportes: { genres: [14] },
  Simulación: { genres: [13] },
  'Mundo abierto': { themes: [38] },
  Narrativo: { genres: [34], themes: [31] },
  Sandbox: { themes: [33] },
  Indie: { genres: [32] },
  Multijugador: { genres: [36] },
};

/** Every keyword slug some genre or occasion needs: looked up once, then kept. */
export const KEYWORD_SLUGS = [
  ...new Set([...Object.values(GENRE_IDS).flatMap((g) => g.keywords ?? []), ...OCCASION_SLUGS]),
];

export function keywordIdsQuery(): string {
  return `fields id,slug; where slug = (${KEYWORD_SLUGS.map((s) => `"${s}"`).join(',')}); limit 50;`;
}

const FAMILIES = new Set<Family>(['playstation', 'xbox', 'nintendo', 'pc', 'mobile', 'retro']);
const ERAS = new Set<Era>(['upcoming', '2020s', '2010s', '2000s', '1990s', 'classic']);
const SORTS = new Set<Sort>(['relevance', 'popular', 'rating', 'newest']);

/** The request's filters, or null if something in it makes no sense. */
export function parseBrowse(query: Record<string, string>): BrowseFilters | null {
  const q = cleanSearch(query.q ?? '').toLowerCase();
  if (q.length === 1) return null;
  const families = (query.platforms ?? '')
    .split(',')
    .map((s) => s.trim().toLowerCase())
    .filter(Boolean);
  if (families.some((f) => !FAMILIES.has(f as Family))) return null;
  const genre = query.genre?.trim() || null;
  if (genre !== null && !Object.hasOwn(GENRE_IDS, genre)) return null;
  const era = (query.era?.trim() || null) as Era | null;
  if (era !== null && !ERAS.has(era)) return null;
  const occasion = parseOccasion(query.occasion);
  if (occasion === undefined) return null;
  const sort = (query.sort?.trim() || (q ? 'relevance' : 'popular')) as Sort;
  if (!SORTS.has(sort)) return null;
  const limit = Math.min(30, Math.max(1, Math.trunc(Number(query.limit ?? 24)) || 24));
  const offset = Math.trunc(Number(query.offset ?? 0));
  if (!Number.isFinite(offset) || offset < 0 || offset > 480) return null;
  return {
    q,
    families: [...new Set(families)].sort() as Family[],
    genre,
    era,
    occasion,
    sort,
    offset,
    limit,
  };
}

/** A cache key: the same filters, the same answer. */
export function browseKey(f: BrowseFilters): string {
  return ['b4', f.q, f.families.join('+'), f.genre ?? '', f.era ?? '', f.occasion ?? '', f.sort, f.offset, f.limit].join(':');
}

const YEAR = (y: number) => Math.trunc(Date.UTC(y, 0, 1) / 1000);

const FIELDS =
  'fields name,cover.image_id,first_release_date,genres.name,themes.name,keywords.name,' +
  // parent_game: what a port was ported from, to show it once, as its original.
  'platforms.name,total_rating,total_rating_count,hypes,summary,game_type,version_parent,parent_game;';

/**
 * The IGDB query for [f]. IGDB won't sort a text search, so with words the
 * order is its relevance and the handler re-sorts the page if asked.
 * [keywordIds] are the ids of [KEYWORD_SLUGS] that IGDB knows.
 */
export function browseQuery(f: BrowseFilters, keywordIds: Map<string, number>, nowSeconds: number): string {
  const now = Math.trunc(nowSeconds);
  const where = ['version_parent = null'];
  if (f.families.length) {
    where.push(`platforms = (${f.families.flatMap((x) => FAMILY_PLATFORMS[x]).join(',')})`);
  }
  if (f.genre) {
    const g = GENRE_IDS[f.genre];
    const any: string[] = [];
    if (g.genres?.length) any.push(`genres = (${g.genres.join(',')})`);
    if (g.themes?.length) any.push(`themes = (${g.themes.join(',')})`);
    const kws = (g.keywords ?? []).map((k) => keywordIds.get(k)).filter((n): n is number => n !== undefined);
    if (kws.length) any.push(`keywords = (${kws.join(',')})`);
    // A genre only made of keywords IGDB doesn't know: nothing matches.
    where.push(any.length ? `(${any.join(' | ')})` : 'id = 0');
  }
  if (f.occasion) where.push(...occasionWhere(f.occasion, keywordIds));
  switch (f.era) {
    case 'upcoming':
      where.push(`first_release_date > ${now}`);
      break;
    case '2020s':
      where.push(`first_release_date >= ${YEAR(2020)} & first_release_date < ${YEAR(2030)}`);
      break;
    case '2010s':
      where.push(`first_release_date >= ${YEAR(2010)} & first_release_date < ${YEAR(2020)}`);
      break;
    case '2000s':
      where.push(`first_release_date >= ${YEAR(2000)} & first_release_date < ${YEAR(2010)}`);
      break;
    case '1990s':
      where.push(`first_release_date >= ${YEAR(1990)} & first_release_date < ${YEAR(2000)}`);
      break;
    case 'classic':
      where.push(`first_release_date < ${YEAR(1990)}`);
      break;
  }

  // IGDB pages can lose a few rows (bundles, DLCs dropped afterwards), so
  // it's asked for a little more than shown.
  // Words ask for IGDB's whole first answer: it is re-ranked by how well
  // each name fits and how known the game is (rankSearch).
  const ask = f.q ? 50 : Math.min(50, f.limit + 8);
  const page = `limit ${ask}; offset ${f.offset};`;
  if (f.q) {
    return `search "${f.q}"; ${FIELDS} where ${where.join(' & ')}; ${page}`;
  }
  let sort: string;
  if (f.era === 'upcoming') {
    // What's coming, soonest first; only what people are waiting for.
    where.push('hypes > 0');
    sort = 'first_release_date asc';
  } else {
    switch (f.sort) {
      case 'rating':
        where.push('total_rating_count >= 10');
        sort = 'total_rating desc';
        break;
      case 'newest':
        where.push(`first_release_date <= ${now}`, '(total_rating_count > 0 | hypes > 0)');
        sort = 'first_release_date desc';
        break;
      default:
        where.push('total_rating_count > 0');
        sort = 'total_rating_count desc';
    }
  }
  return `${FIELDS} where ${where.join(' & ')}; sort ${sort}; ${page}`;
}

/** A searched page in the asked order (IGDB only gives relevance). */
export function sortPage<T extends { rating: number | null; year: number | null }>(rows: T[], sort: Sort): T[] {
  if (sort === 'rating') return [...rows].sort((a, b) => (b.rating ?? -1) - (a.rating ?? -1));
  if (sort === 'newest') return [...rows].sort((a, b) => (b.year ?? -1) - (a.year ?? -1));
  return rows;
}

/** Lowercase words without accents or punctuation: "Pokémon: Rojo" → "pokemon rojo". */
function plain(s: string): string {
  return s
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();
}

const ROMAN = ['i', 'ii', 'iii', 'iv', 'v', 'vi', 'vii', 'viii', 'ix', 'x', 'xi', 'xii', 'xiii', 'xiv', 'xv', 'xvi', 'xvii', 'xviii', 'xix', 'xx'];

/**
 * The same words with every number written one way: "Final Fantasy VII"
 * and "final fantasy 7" read alike. Both sides of a comparison pass here,
 * so a letter taken for a numeral ("Mega Man X") is taken so on both.
 */
function numbered(s: string): string {
  return s
    .split(' ')
    .map((w) => {
      const n = ROMAN.indexOf(w);
      return n > 0 ? String(n + 1) : w;
    })
    .join(' ');
}

/**
 * The search with its numbers written the other way (7 → VII, VII → 7),
 * for a second look: IGDB's text search takes them as different words.
 * Null when it has none worth turning (a lone "i" or "v" stays a letter
 * unless it ends a name of more words).
 */
export function numeralTwin(q: string): string | null {
  const words = q.trim().split(/\s+/);
  let changed = false;
  const twin = words.map((w, i) => {
    const lower = w.toLowerCase();
    const n = Number(lower);
    if (/^\d{1,2}$/.test(lower) && n >= 2 && n <= 20 && i > 0) {
      changed = true;
      return ROMAN[n - 1].toUpperCase();
    }
    const r = ROMAN.indexOf(lower);
    if (r >= 1 && i > 0 && (lower.length > 1 || i === words.length - 1)) {
      changed = true;
      return String(r + 1);
    }
    return w;
  });
  return changed ? twin.join(' ') : null;
}

const num = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) ? v : 0);

/**
 * IGDB's text search orders by its own relevance, which knows nothing of
 * how known a game is: "god of" put unknown games before God of War. Each
 * row scores how well its name fits the words (the same name, starting with
 * them, or every word starting one of its words) plus how many people rated
 * or wait for it, on a log scale: the famous one wins unless an unknown one
 * fits much better. Ties keep IGDB's order.
 */
export function rankSearch<T extends Record<string, unknown>>(rows: T[], q: string): T[] {
  const words = numbered(plain(q));
  const each = words.split(' ').filter(Boolean);
  const score = (r: T) => {
    const name = numbered(plain(typeof r.name === 'string' ? r.name : ''));
    const parts = name.split(' ');
    let fit = 0;
    if (name === words) fit = 1.5;
    else if (name.startsWith(words)) fit = 1;
    else if (each.every((w) => parts.some((p) => p.startsWith(w)))) fit = 0.5;
    return fit + Math.log10(1 + num(r.total_rating_count) + num(r.hypes));
  };
  return rows
    .map((r, i) => ({ r, i, s: score(r) }))
    .sort((a, b) => b.s - a.s || a.i - b.i)
    .map((x) => x.r);
}
