/**
 * IGDB, seen through Constelar's eyes: Apicalypse queries, the Twitch app
 * token, and the mapping from IGDB's genres and platforms onto Constelar's
 * own catalog (lib/domain/catalog/catalog.dart), so every genre the app
 * sees is a constellation it knows.
 */

export type Fetch = (url: string, init?: { method?: string; headers?: Record<string, string>; body?: string }) => Promise<{
  status: number;
  ok: boolean;
  json(): Promise<unknown>;
  text(): Promise<string>;
}>;

/** A game as the app receives it. */
export interface GameResult {
  id: number;
  name: string;
  /** Release year, if known. */
  year: number | null;
  /** IGDB image id: https://images.igdb.com/igdb/image/upload/t_cover_big/<id>.jpg */
  coverId: string | null;
  /** Constelar genres (Catalog.genres), most specific first. */
  genres: string[];
  /** Constelar platforms (Catalog.platforms). */
  platforms: string[];
  /** 0..100, critics and users together. */
  rating: number | null;
  summary: string | null;
  /** The day it came (or comes) out, YYYY-MM-DD: what's still to come shows it. */
  releaseDate: string | null;
}

/** One platform's launch: an exact day, or IGDB's own words ("Q4 2026", "TBD"). */
export interface Release {
  /** IGDB's platform name, tidied ("PC (Windows)", "PlayStation 5"). */
  platform: string;
  /** YYYY-MM-DD, when the day is known. */
  date: string | null;
  /** What IGDB says when the day isn't known. */
  label: string | null;
  /** How well [date] is known (see [datePrecision]); null without one. */
  precision: DatePrecision | null;
}

/** IGDB dates a launch of which only the year, the quarter or the month is
 * known on the last day of it. */
export type DatePrecision = 'day' | 'month' | 'quarter' | 'year';

/** A trailer or gameplay video, on YouTube. */
export interface GameVideo {
  youtubeId: string;
  /** IGDB's name for it ("Trailer", "Gameplay video"), if any. */
  name: string | null;
}

/** A game with everything /game knows: its launch, day by day and platform by platform. */
export interface GameDetails extends GameResult {
  /** YYYY-MM-DD of its first launch, if known. */
  releaseDate: string | null;
  /** How well that day is known; null when IGDB doesn't say. */
  releasePrecision: DatePrecision | null;
  /** Every platform it's on, by its real name. */
  platformNames: string[];
  /** Each platform's first launch, earliest first. */
  releases: Release[];
  /** IGDB image ids of screenshots, then artworks: https://images.igdb.com/igdb/image/upload/t_screenshot_big/<id>.jpg */
  screenshots: string[];
  /** Trailers first, then the rest. */
  videos: GameVideo[];
  /** The language [summary] is in: IGDB writes in English; the handler may translate it. */
  summaryLang: string;
  /** The story it tells (not what the game is): IGDB's storyline, when it has one. */
  storyline: string | null;
  /** The language [storyline] is in, like [summaryLang]. */
  storylineLang: string;
  /** Who made it, and who brought it out. */
  developers: string[];
  publishers: string[];
  /** Each of those companies' IGDB id, by its name: for its page of worlds. */
  companyIds: Record<string, number>;
  /** How it's played: 'single', 'multi', 'coop', 'split', 'mmo', 'royale'. */
  modes: string[];
  /** Only played with others online (no single player, no shared screen): no story to finish. */
  onlineOnly: boolean;
  /** How long it takes, from IGDB players; null when nobody reported it. */
  timeToBeat: TimeToBeat | null;
  /** Its DLCs, expansions and other versions, oldest first. */
  extras: GameExtra[];
  /** Its franchises and series ("Resident Evil"), for finding its adaptations. */
  franchises: string[];
  /** Where to get it: one page per store, as IGDB links them. */
  stores: GameStore[];
}

/** The stores a world's pages can be on. */
export type StoreKind = 'steam' | 'epic' | 'gog' | 'nintendo' | 'playstation' | 'xbox' | 'apple' | 'google' | 'itch';

/** A world's page on a store. */
export interface GameStore {
  store: StoreKind;
  url: string;
}

/** What a game's extras are, as IGDB groups them. */
export type ExtraKind = 'dlc' | 'expansion' | 'standalone' | 'remake' | 'remaster';

/** A DLC, an expansion or another version of a game, small enough for a row of covers. */
export interface GameExtra {
  id: number;
  name: string;
  year: number | null;
  coverId: string | null;
  kind: ExtraKind;
}

/** Hours to finish, by how far: the story alone, story and extras, all of it. */
export interface TimeToBeat {
  main: number | null;
  extras: number | null;
  complete: number | null;
  /** How many players it's based on. */
  count: number;
}

// ── Apicalypse ──

const FIELDS =
  'fields name,cover.image_id,first_release_date,genres.name,themes.name,keywords.name,' +
  'platforms.name,total_rating,total_rating_count,hypes,summary,game_type,version_parent,parent_game;';

/**
 * No erotic games (IGDB's theme 42) in anything the app offers: searches,
 * rows, similar ones, sagas and studios. A game asked for by its own id
 * (/game, a Steam library) is someone's already, and is answered.
 */
export const NOT_EROTIC = '(themes = null | themes != (42))';

/** Strips what could break out of an Apicalypse string. */
export function cleanSearch(q: string): string {
  return q.replace(/["\\;]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 80);
}

export function searchQuery(q: string, limit: number): string {
  // Asks for more than shown: DLCs and bundles are dropped afterwards.
  return `search "${cleanSearch(q)}"; ${FIELDS} where version_parent = null & ${NOT_EROTIC}; limit 50;`;
}

/** IGDB's fields for a game's extras, and what each holds. */
const EXTRA_FIELDS: [string, ExtraKind][] = [
  ['expansions', 'expansion'],
  ['standalone_expansions', 'standalone'],
  ['dlcs', 'dlc'],
  ['remakes', 'remake'],
  ['remasters', 'remaster'],
];

/** A game's franchises and series, by name. */
const FRANCHISE_FIELDS = 'franchise.name,franchises.name,collections.name';

/** /game asks for more than the lists: every platform's launch day. */
const DETAIL_FIELDS =
  FIELDS.replace(/;$/, '') +
  ',release_dates.date,release_dates.human,release_dates.platform.name' +
  ',screenshots.image_id,artworks.image_id,videos.video_id,videos.name' +
  ',storyline,involved_companies.company.name,involved_companies.developer,involved_companies.publisher' +
  ',game_modes.name,websites.url,external_games.url' +
  // The same world on other consoles: its ports, and what it was ported from.
  ',ports.platforms.name,ports.release_dates.date,ports.release_dates.human,ports.release_dates.platform.name' +
  ',parent_game.platforms.name,parent_game.release_dates.date,parent_game.release_dates.human,parent_game.release_dates.platform.name' +
  ',' + FRANCHISE_FIELDS +
  EXTRA_FIELDS.map(([field]) => `,${field}.name,${field}.cover.image_id,${field}.first_release_date`).join('') +
  ';';

export function gameQuery(id: number): string {
  return `${DETAIL_FIELDS} where id = ${Math.trunc(id)};`;
}

/** /originals: the games a search finds, with their franchises and how
 * many rated them (the known ones first). */
export function originalsQuery(q: string): string {
  return (
    `search "${cleanSearch(q)}"; ${FIELDS.replace(/;$/, '')},${FRANCHISE_FIELDS}; ` +
    `where version_parent = null & cover != null & ${NOT_EROTIC}; limit 30;`
  );
}

/** Games with [q] somewhere in their name, the best known first: IGDB's
 * search wants whole words, and finds nothing for "hollow kni". */
export function containsQuery(q: string): string {
  return `${FIELDS} where name ~ *"${cleanSearch(q)}"* & version_parent = null & ${NOT_EROTIC}; sort total_rating_count desc; limit 20;`;
}

/** The most rated games, [offset] on: the names searches are corrected to. */
export function knownGamesQuery(offset: number): string {
  return (
    'fields name,alternative_names.name,total_rating_count,game_type; ' +
    `where total_rating_count >= 10 & version_parent = null & ${NOT_EROTIC}; sort total_rating_count desc; limit 500; offset ${Math.trunc(offset)};`
  );
}

/** Step one of /similar: the ids IGDB lists as similar to a game. */
export function similarIdsQuery(id: number): string {
  return `fields similar_games; where id = ${Math.trunc(id)};`;
}

/** Step two: those games, whole. */
export function idsQuery(ids: number[], limit: number): string {
  const clean = ids.filter((n) => Number.isInteger(n) && n > 0).slice(0, 50);
  return `${FIELDS} where id = (${clean.join(',')}) & version_parent = null & ${NOT_EROTIC}; limit ${Math.max(1, Math.min(clean.length, limit * 2, 50))};`;
}

/** Up to 500 games by id, whole, editions included (a Steam library's). */
export function idsPageQuery(ids: number[]): string {
  return `${FIELDS} where id = (${ids.map(Math.trunc).join(',')}); limit 500;`;
}

/** Well-rated games from the last year: the search screen before typing. */
export function trendingQuery(nowSeconds: number, limit: number): string {
  const yearAgo = Math.trunc(nowSeconds - 365 * 24 * 3600);
  return (
    `${FIELDS} where first_release_date > ${yearAgo} & first_release_date < ${Math.trunc(nowSeconds)} ` +
    `& total_rating_count > 20 & version_parent = null & ${NOT_EROTIC}; sort total_rating desc; limit ${Math.min(limit * 2, 50)};`
  );
}

// ── Mapping ──

/** IGDB game types that aren't a world of their own: DLC, bundle, mod, episode, season, pack, update. */
export const NOT_A_GAME = new Set([1, 3, 5, 6, 7, 13, 14]);

// Maps, not objects: an object also answers to "constructor", and IGDB's
// keywords may be any word.
const GENRES = new Map(Object.entries({
  fighting: 'Lucha',
  shooter: 'Shooter',
  platform: 'Plataformas',
  puzzle: 'Puzzle',
  racing: 'Carreras',
  'real time strategy (rts)': 'Estrategia',
  'role-playing (rpg)': 'RPG',
  simulator: 'Simulación',
  sport: 'Deportes',
  strategy: 'Estrategia',
  'turn-based strategy (tbs)': 'Estrategia',
  tactical: 'Estrategia',
  "hack and slash/beat 'em up": 'Acción',
  adventure: 'Aventura',
  indie: 'Indie',
  arcade: 'Acción',
  'visual novel': 'Narrativo',
  'card & board game': 'Estrategia',
  moba: 'Multijugador',
  'point-and-click': 'Aventura',
}));

const THEMES = new Map(Object.entries({
  action: 'Acción',
  horror: 'Terror',
  survival: 'Terror',
  sandbox: 'Sandbox',
  'open world': 'Mundo abierto',
  drama: 'Narrativo',
  '4x (explore, expand, exploit, and exterminate)': 'Estrategia',
}));

/** Keywords that name a genre IGDB doesn't have. */
const KEYWORDS = new Map(Object.entries({
  metroidvania: 'Metroidvania',
  soulslike: 'Soulslike',
  'souls-like': 'Soulslike',
  roguelike: 'Roguelike',
  roguelite: 'Roguelike',
  'rogue-lite': 'Roguelike',
  'rogue-like': 'Roguelike',
}));

/** The specific ones go first: "Metroidvania" says more than "Acción". */
const SPECIFIC = ['Metroidvania', 'Soulslike', 'Roguelike', 'Terror', 'Mundo abierto', 'Sandbox'];

const PLATFORMS: [RegExp, string][] = [
  [/^nintendo switch 2$/i, 'Switch 2'],
  [/^nintendo switch$/i, 'Switch'],
  [/^playstation 5$/i, 'PlayStation 5'],
  [/^playstation 4$/i, 'PlayStation 4'],
  [/^xbox one$/i, 'Xbox One'],
  [/^steamdeck$|^steam deck$/i, 'Steam Deck'],
  [/^pc \(microsoft windows\)$|^mac$|^linux$/i, 'PC'],
  [/^android$|^ios$/i, 'Móvil'],
  [/nintendo entertainment system|famicom|family computer|\bs?nes\b|nintendo 64|gamecube|wii|game ?boy|playstation( 2| 3)?$|playstation portable|playstation vita|ps vita|xbox( 360)?$|dreamcast|genesis|mega drive|saturn|atari|arcade|neo geo|nintendo ds|nintendo 3ds/i, 'Retro'],
];

type Named = { name?: unknown };

function names(list: unknown): string[] {
  if (!Array.isArray(list)) return [];
  return list.map((x: Named) => (typeof x?.name === 'string' ? x.name : '')).filter(Boolean);
}

export function mapGenres(raw: { genres?: unknown; themes?: unknown; keywords?: unknown }): string[] {
  const out = new Set<string>();
  for (const k of names(raw.keywords)) {
    const g = KEYWORDS.get(k.toLowerCase());
    if (g) out.add(g);
  }
  for (const t of names(raw.themes)) {
    const g = THEMES.get(t.toLowerCase());
    if (g) out.add(g);
  }
  for (const n of names(raw.genres)) {
    const g = GENRES.get(n.toLowerCase());
    if (g) out.add(g);
  }
  const all = [...out];
  return [...SPECIFIC.filter((g) => out.has(g)), ...all.filter((g) => !SPECIFIC.includes(g))].slice(0, 5);
}

export function mapPlatforms(list: unknown): string[] {
  const out = new Set<string>();
  for (const n of names(list)) {
    // IGDB lists the two Xbox Series as one platform; Constelar keeps them apart.
    if (/^xbox series/i.test(n)) {
      out.add('Xbox Series X').add('Xbox Series S');
      continue;
    }
    const hit = PLATFORMS.find(([re]) => re.test(n));
    if (hit) out.add(hit[1]);
  }
  return [...out];
}

export function toResult(raw: Record<string, unknown>): GameResult | null {
  if (typeof raw.id !== 'number' || typeof raw.name !== 'string') return null;
  if (typeof raw.game_type === 'number' && NOT_A_GAME.has(raw.game_type)) return null;
  const cover = raw.cover as { image_id?: unknown } | undefined;
  const release = typeof raw.first_release_date === 'number' ? new Date(raw.first_release_date * 1000) : null;
  return {
    id: raw.id,
    name: raw.name,
    year: release ? release.getUTCFullYear() : null,
    coverId: typeof cover?.image_id === 'string' ? cover.image_id : null,
    genres: mapGenres(raw),
    platforms: mapPlatforms(raw.platforms),
    rating: typeof raw.total_rating === 'number' ? Math.round(raw.total_rating) : null,
    summary: typeof raw.summary === 'string' ? raw.summary : null,
    releaseDate: typeof raw.first_release_date === 'number' ? day(raw.first_release_date) : null,
  };
}

type Raw = Record<string, unknown>;

/** What a port (IGDB game type 11) was ported from; null for anything else. */
export function portOf(raw: Raw): number | null {
  if (raw.game_type !== 11) return null;
  const p = raw.parent_game as unknown;
  if (typeof p === 'number') return p;
  const id = (p as { id?: unknown } | null)?.id;
  return typeof id === 'number' ? id : null;
}

/** A name to tell the same world by: lowercase, letters and digits only. */
function sameName(name: unknown): string {
  return typeof name === 'string' ? name.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, '') : '';
}

/** [into]'s platforms, with [from]'s too. */
function addPlatforms(into: Raw, from: Raw): void {
  const mine = Array.isArray(into.platforms) ? (into.platforms as Raw[]) : [];
  const known = new Set(mine.map((p) => p?.name));
  const more = (Array.isArray(from.platforms) ? (from.platforms as Raw[]) : []).filter((p) => !known.has(p?.name));
  if (more.length) into.platforms = [...mine, ...more];
}

/**
 * The same world on another console is one result: a port folds into its
 * original, by id or by name, wherever the first of the two was, and the
 * original gains the port's platforms. Remakes, remasters and other games
 * of the same name stay apart. [orphans] are the originals of ports whose
 * original isn't among [rows] (each port once per original).
 */
export function foldPorts(rows: Raw[]): { rows: Raw[]; orphans: Map<number, Raw> } {
  const byId = new Map<number, Raw>();
  const byName = new Map<string, Raw>();
  for (const r of rows) {
    if (portOf(r) !== null || typeof r.id !== 'number') continue;
    byId.set(r.id, r);
    const n = sameName(r.name);
    if (n && !byName.has(n)) byName.set(n, r);
  }
  const out: Raw[] = [];
  const shown = new Set<Raw>();
  const orphans = new Map<number, Raw>();
  for (const r of rows) {
    const parent = portOf(r);
    if (parent === null) {
      if (!shown.has(r)) out.push(r);
      shown.add(r);
      continue;
    }
    const original = byId.get(parent) ?? byName.get(sameName(r.name));
    if (original) {
      addPlatforms(original, r);
      if (!shown.has(original)) out.push(original);
      shown.add(original);
      continue;
    }
    const first = orphans.get(parent);
    if (first) {
      addPlatforms(first, r);
      continue;
    }
    orphans.set(parent, r);
    out.push(r);
  }
  return { rows: out, orphans };
}

/**
 * [foldPorts], then each port left alone becomes its original, asked with
 * [ask] (one query for all): the original's page holds every console. A port
 * whose original can't be had, or isn't a world, stays as it is.
 */
export async function unport(rows: Raw[], ask: (ids: number[]) => Promise<Raw[]>): Promise<Raw[]> {
  const folded = foldPorts(rows);
  if (folded.orphans.size === 0) return folded.rows;
  let found: Raw[] = [];
  try {
    found = await ask([...folded.orphans.keys()]);
  } catch {
    return folded.rows;
  }
  const byId = new Map(found.filter((r) => toResult(r) !== null).map((r) => [r.id as number, r]));
  const there = new Set(folded.rows.map((r) => r.id));
  const out: Raw[] = [];
  for (const r of folded.rows) {
    const parent = portOf(r);
    const original = parent === null ? undefined : byId.get(parent);
    if (!original) {
      out.push(r);
    } else if (!there.has(original.id)) {
      addPlatforms(original, r);
      there.add(original.id);
      out.push(original);
    }
  }
  return out;
}

const day = (unix: number) => new Date(unix * 1000).toISOString().slice(0, 10);

/**
 * IGDB's platform names, a little shorter where they're long. "Xbox Series
 * X|S" is two consoles, so it becomes two names.
 */
export function tidyPlatform(name: string): string[] {
  if (/^xbox series x\s*\|\s*s$/i.test(name)) return ['Xbox Series X', 'Xbox Series S'];
  return [name.replace(/^PC \(Microsoft Windows\)$/, 'PC (Windows)')];
}

/**
 * How well a launch is known, from IGDB's words for it: "2026" is a year,
 * "Q4 2026" a quarter, "Dec 2026" a month. Null when it says nothing; any
 * other words are a day's ("Dec 25, 2026").
 */
export function datePrecision(human: unknown): DatePrecision | null {
  if (typeof human !== 'string' || !human.trim()) return null;
  const s = human.trim();
  if (/^\d{4}$/.test(s)) return 'year';
  if (/^(q[1-4][\s-]*\d{4}|\d{4}[\s-]*q[1-4])$/i.test(s)) return 'quarter';
  if (/^([a-z]{3,9}\.?[\s-]*\d{4}|\d{4}[\s-]*[a-z]{3,9})$/i.test(s)) return 'month';
  return 'day';
}

/** How well the launch on [unix] is known: as the best known of [list]'s on
 * that date says. */
function precisionOn(unix: number, list: unknown): DatePrecision | null {
  if (!Array.isArray(list)) return null;
  const said = (list as { date?: unknown; human?: unknown }[])
    .filter((r) => r?.date === unix)
    .map((r) => datePrecision(r.human));
  return (['day', 'month', 'quarter', 'year'] as const).find((p) => said.includes(p)) ?? null;
}

/** Each platform's earliest launch, earliest first; unknown days last. */
export function mapReleases(list: unknown): Release[] {
  if (!Array.isArray(list)) return [];
  const best = new Map<string, Release & { unix: number | null }>();
  for (const r of list as { date?: unknown; human?: unknown; platform?: Named }[]) {
    if (typeof r?.platform?.name !== 'string') continue;
    const unix = typeof r.date === 'number' ? r.date : null;
    const label = typeof r.human === 'string' ? r.human : null;
    for (const name of tidyPlatform(r.platform.name)) {
      const old = best.get(name);
      // A known day beats an unknown one; an earlier day beats a later one.
      if (!old || (unix !== null && (old.unix === null || unix < old.unix))) {
        best.set(name, {
          platform: name,
          date: unix === null ? null : day(unix),
          label: unix === null ? label : null,
          precision: unix === null ? null : datePrecision(label),
          unix,
        });
      }
    }
  }
  return [...best.values()]
    .sort((a, b) => (a.unix ?? Infinity) - (b.unix ?? Infinity) || a.platform.localeCompare(b.platform))
    .map(({ platform, date, label, precision }) => ({ platform, date, label, precision }));
}

function imageIds(list: unknown): string[] {
  if (!Array.isArray(list)) return [];
  return list.map((x: { image_id?: unknown }) => (typeof x?.image_id === 'string' ? x.image_id : '')).filter(Boolean);
}

/** Screenshots first (they show the game), then artworks; at most 12. */
export function mapScreenshots(raw: { screenshots?: unknown; artworks?: unknown }): string[] {
  return [...new Set([...imageIds(raw.screenshots), ...imageIds(raw.artworks)])].slice(0, 12);
}

/** YouTube ids only (11 characters), trailers first; at most 6. */
export function mapVideos(list: unknown): GameVideo[] {
  if (!Array.isArray(list)) return [];
  const seen = new Set<string>();
  const out: GameVideo[] = [];
  for (const v of list as { video_id?: unknown; name?: unknown }[]) {
    const id = typeof v?.video_id === 'string' ? v.video_id : '';
    if (!/^[A-Za-z0-9_-]{11}$/.test(id) || seen.has(id)) continue;
    seen.add(id);
    out.push({ youtubeId: id, name: typeof v.name === 'string' && v.name.trim() ? v.name.trim() : null });
  }
  const trailer = (v: GameVideo) => (/trailer|tráiler/i.test(v.name ?? '') ? 0 : 1);
  return out.sort((a, b) => trailer(a) - trailer(b)).slice(0, 6);
}

/** The companies behind a game, split into who made it and who published it. */
export function mapCompanies(list: unknown): {
  developers: string[];
  publishers: string[];
  companyIds: Record<string, number>;
} {
  const developers = new Set<string>();
  const publishers = new Set<string>();
  const ids = new Map<string, number>();
  if (Array.isArray(list)) {
    for (const c of list as { company?: Named & { id?: unknown }; developer?: unknown; publisher?: unknown }[]) {
      const name = typeof c?.company?.name === 'string' ? c.company.name.trim() : '';
      if (!name) continue;
      if (c.developer === true) developers.add(name);
      if (c.publisher === true) publishers.add(name);
      if (typeof c.company?.id === 'number' && !ids.has(name)) ids.set(name, c.company.id);
    }
  }
  const shown = { developers: [...developers].slice(0, 4), publishers: [...publishers].slice(0, 4) };
  const companyIds: Record<string, number> = {};
  for (const name of [...shown.developers, ...shown.publishers]) {
    const id = ids.get(name);
    if (id !== undefined) companyIds[name] = id;
  }
  return { ...shown, companyIds };
}

// ── A world's saga, a studio's worlds, many times at once ──

/** /saga's first step: the series and franchises a game is in. */
export function sagaOfQuery(id: number): string {
  return `fields collections.name,franchise.name,franchises.name; where id = ${Math.trunc(id)};`;
}

/** The series a saga is told by: the game's first series, else its franchise. */
export function pickSaga(raw: Raw | undefined): { field: 'collections' | 'franchises'; id: number; name: string } | null {
  if (!raw) return null;
  const named = (v: unknown) => {
    const o = v as { id?: unknown; name?: unknown } | null;
    return typeof o?.id === 'number' && typeof o.name === 'string' && o.name.trim()
      ? { id: o.id, name: o.name.trim() }
      : null;
  };
  const series = (Array.isArray(raw.collections) ? raw.collections : []).map(named).find((x) => x !== null);
  if (series) return { field: 'collections', ...series };
  const franchise =
    named(raw.franchise) ?? (Array.isArray(raw.franchises) ? raw.franchises : []).map(named).find((x) => x !== null);
  return franchise ? { field: 'franchises', ...franchise } : null;
}

/**
 * /saga's second step: the worlds of that series or franchise that are
 * out, whole games (no DLC, mods, forks, packs or episodes), with a cover:
 * the best known first, to be kept by [sagaWorthy] and put in order.
 */
export function sagaQuery(saga: { field: 'collections' | 'franchises'; id: number }, nowSeconds: number): string {
  const id = Math.trunc(saga.id);
  const where = saga.field === 'collections' ? `collections = (${id})` : `(franchises = (${id}) | franchise = ${id})`;
  return (
    `${FIELDS} where ${where} & version_parent = null & cover != null & first_release_date != null ` +
    `& first_release_date <= ${Math.trunc(nowSeconds)} & game_type = (${SAGA_TYPES.join(',')}) & ${NOT_EROTIC}; ` +
    'sort total_rating_count desc; limit 50;'
  );
}

/** Whole games: a main game, a standalone expansion, a remake, a remaster, an expanded game. */
const SAGA_TYPES = [0, 4, 8, 9, 10];

/**
 * What of a saga is worth showing: out already (a date, not in the
 * future), with a cover, a whole game, and known by some (a series, by a
 * few; a franchise, which gathers far more and far smaller things, by
 * more). The asked world always stays, as do ports, judged by their original.
 */
export function sagaWorthy(rows: Raw[], nowSeconds: number, field: 'collections' | 'franchises', keep: number): Raw[] {
  const fame = field === 'collections' ? 3 : 15;
  return rows.filter((r) => {
    if (r.id === keep) return true;
    const date = r.first_release_date;
    if (typeof date !== 'number' || date > nowSeconds) return false;
    if (!(r.cover as { image_id?: unknown } | undefined)?.image_id) return false;
    if (typeof r.game_type === 'number' && !SAGA_TYPES.includes(r.game_type) && portOf(r) === null) return false;
    const count = typeof r.total_rating_count === 'number' ? r.total_rating_count : 0;
    return count >= fame;
  });
}

/** /studio's first step: the company, its logo and what it made (or else published). */
export function studioQuery(id: number): string {
  return `fields name,logo.image_id,country,developed,published; where id = ${Math.trunc(id)};`;
}

/** /studio's second step: the best known of those worlds. */
export function studioGamesQuery(ids: number[]): string {
  const clean = ids.filter((n) => Number.isInteger(n) && n > 0).slice(0, 400);
  // With a cover: a nameless placeholder ("Untitled sequel") is not one of its worlds yet.
  return `${FIELDS} where id = (${clean.join(',')}) & version_parent = null & cover != null & ${NOT_EROTIC}; sort total_rating_count desc; limit 50;`;
}

/** Many games' times at once, for lists (how long each still takes). */
export function timesToBeatQuery(ids: number[]): string {
  const clean = ids.filter((n) => Number.isInteger(n) && n > 0).slice(0, 50);
  return `fields game_id,hastily,normally,completely,count; where game_id = (${clean.join(',')}); limit 50;`;
}

/** Oldest first; the ones with no day yet (still to come) last. */
export function byRelease<T extends { releaseDate: string | null; name: string }>(list: T[], newestFirst = false): T[] {
  return [...list].sort((a, b) => {
    if (a.releaseDate === b.releaseDate) return a.name.localeCompare(b.name);
    if (a.releaseDate === null) return 1;
    if (b.releaseDate === null) return -1;
    return (a.releaseDate < b.releaseDate ? -1 : 1) * (newestFirst ? -1 : 1);
  });
}

/** /game's second question: how long it takes (IGDB's game_time_to_beats). */
export function timeToBeatQuery(id: number): string {
  return `fields hastily,normally,completely,count; where game_id = ${Math.trunc(id)};`;
}

const MODES: [RegExp, string][] = [
  [/^single player$/i, 'single'],
  [/^multiplayer$/i, 'multi'],
  [/^co-operative$/i, 'coop'],
  [/^split screen$/i, 'split'],
  [/massively multiplayer|\bmmo\b/i, 'mmo'],
  [/battle royale/i, 'royale'],
];

export function mapModes(list: unknown): string[] {
  const out = new Set<string>();
  for (const n of names(list)) {
    const hit = MODES.find(([re]) => re.test(n));
    if (hit) out.add(hit[1]);
  }
  return MODES.map(([, m]) => m).filter((m) => out.has(m));
}

/** Seconds → hours, to the half hour; null for nothing. */
const hours = (s: unknown) => (typeof s === 'number' && s > 0 ? Math.max(0.5, Math.round(s / 1800) / 2) : null);

export function toTimeToBeat(raw: Record<string, unknown> | undefined): TimeToBeat | null {
  if (!raw) return null;
  const t = { main: hours(raw.hastily), extras: hours(raw.normally), complete: hours(raw.completely) };
  if (t.main === null && t.extras === null && t.complete === null) return null;
  return { ...t, count: typeof raw.count === 'number' ? raw.count : 0 };
}

/** Every extra once (expansions win over DLCs), oldest first; unknown years last. */
export function mapExtras(raw: Record<string, unknown>): GameExtra[] {
  const seen = new Set<number>();
  const out: (GameExtra & { at: number })[] = [];
  for (const [field, kind] of EXTRA_FIELDS) {
    const list = raw[field];
    if (!Array.isArray(list)) continue;
    for (const e of list as Record<string, unknown>[]) {
      if (typeof e?.id !== 'number' || typeof e.name !== 'string' || seen.has(e.id)) continue;
      seen.add(e.id);
      const cover = e.cover as { image_id?: unknown } | undefined;
      const at = typeof e.first_release_date === 'number' ? e.first_release_date : Number.MAX_SAFE_INTEGER;
      out.push({
        id: e.id,
        name: e.name,
        year: at === Number.MAX_SAFE_INTEGER ? null : new Date(at * 1000).getUTCFullYear(),
        coverId: typeof cover?.image_id === 'string' ? cover.image_id : null,
        kind,
        at,
      });
    }
  }
  return out.sort((a, b) => a.at - b.at).map(({ at: _, ...e }) => e);
}

export function toDetails(raw: Record<string, unknown>, ttb?: Record<string, unknown>): GameDetails | null {
  const base = toResult(raw);
  if (!base) return null;
  // Its ports' launches and consoles are its own: the same world elsewhere.
  // So are the original's, for a port (not for a remake or a remaster).
  const kin = [portOf(raw) !== null ? raw.parent_game : null, ...(Array.isArray(raw.ports) ? raw.ports : [])].filter(
    (k): k is Raw => typeof k === 'object' && k !== null,
  );
  const releases = mapReleases([
    ...(Array.isArray(raw.release_dates) ? raw.release_dates : []),
    ...kin.flatMap((k) => (Array.isArray(k.release_dates) ? k.release_dates : [])),
  ]);
  const fromReleases = releases.map((r) => r.platform);
  const listed = [raw.platforms, ...kin.map((k) => k.platforms)].flatMap((p) => names(p)).flatMap(tidyPlatform);
  base.platforms = [...new Set([...base.platforms, ...kin.flatMap((k) => mapPlatforms(k.platforms))])];
  const modes = mapModes(raw.game_modes);
  return {
    ...base,
    releaseDate: typeof raw.first_release_date === 'number' ? day(raw.first_release_date) : null,
    releasePrecision:
      typeof raw.first_release_date === 'number' ? precisionOn(raw.first_release_date, raw.release_dates) : null,
    platformNames: [...new Set([...fromReleases, ...listed])],
    releases,
    screenshots: mapScreenshots(raw),
    videos: mapVideos(raw.videos),
    summaryLang: 'en',
    storyline: typeof raw.storyline === 'string' && raw.storyline.trim() ? raw.storyline.trim() : null,
    storylineLang: 'en',
    ...mapCompanies(raw.involved_companies),
    modes,
    // Online only: modes are known, and none is single player nor two on one
    // screen (It Takes Two, A Way Out: no single player, yet a story to finish).
    onlineOnly: modes.length > 0 && !modes.includes('single') && !modes.includes('split'),
    timeToBeat: toTimeToBeat(ttb),
    extras: mapExtras(raw),
    franchises: mapFranchises(raw),
    stores: mapStores(raw),
  };
}

/** Which store a host is, if it's one. */
function storeOf(host: string): StoreKind | null {
  const is = (domain: string) => host === domain || host.endsWith(`.${domain}`);
  if (is('store.steampowered.com')) return 'steam';
  if (is('store.epicgames.com') || is('epicgames.com')) return 'epic';
  if (is('gog.com')) return 'gog';
  if (is('nintendo.com') || is('nintendo.co.jp') || is('nintendo.co.uk') || is('nintendo.es')) return 'nintendo';
  if (is('store.playstation.com')) return 'playstation';
  if (is('xbox.com') || is('apps.microsoft.com') || is('microsoft.com')) return 'xbox';
  if (is('apps.apple.com') || is('itunes.apple.com')) return 'apple';
  if (is('play.google.com')) return 'google';
  if (is('itch.io')) return 'itch';
  return null;
}

/** The order stores are shown in. */
const STORE_ORDER: StoreKind[] = ['steam', 'playstation', 'xbox', 'nintendo', 'epic', 'gog', 'apple', 'google', 'itch'];

/** Its store pages, from its websites and its external games: one per store,
 * in [STORE_ORDER]. */
export function mapStores(raw: Record<string, unknown>): GameStore[] {
  const found = new Map<StoreKind, string>();
  for (const field of ['websites', 'external_games']) {
    const list = raw[field];
    if (!Array.isArray(list)) continue;
    for (const item of list) {
      const url = (item as { url?: unknown })?.url;
      if (typeof url !== 'string') continue;
      let parsed: URL;
      try {
        parsed = new URL(url.trim());
      } catch {
        continue;
      }
      // Stores all serve https: an old http link is upgraded, anything else dropped.
      if (parsed.protocol === 'http:') parsed.protocol = 'https:';
      if (parsed.protocol !== 'https:') continue;
      const store = storeOf(parsed.hostname.toLowerCase());
      if (store && !found.has(store)) found.set(store, parsed.toString());
    }
  }
  return STORE_ORDER.filter((s) => found.has(s)).map((store) => ({ store, url: found.get(store)! }));
}

/** The franchise, then the others, then the series: each name once, at most six. */
export function mapFranchises(raw: Record<string, unknown>): string[] {
  const out: string[] = [];
  const add = (v: unknown) => {
    const name = typeof (v as { name?: unknown })?.name === 'string' ? ((v as { name: string }).name).trim() : '';
    if (name && !out.some((n) => n.toLowerCase() === name.toLowerCase())) out.push(name);
  };
  add(raw.franchise);
  for (const field of ['franchises', 'collections']) {
    const list = raw[field];
    if (Array.isArray(list)) list.forEach(add);
  }
  return out.slice(0, 6);
}

// ── The Twitch app token ──

/**
 * Twitch's client-credentials token, kept until a minute before it expires
 * (they last about two months). One per function instance.
 */
export class TwitchToken {
  private token: string | null = null;
  private expiresAt = 0;
  private pending: Promise<string> | null = null;

  constructor(
    private readonly fetch: Fetch,
    private readonly clientId: () => string,
    private readonly clientSecret: () => string,
    private readonly now: () => number = Date.now,
  ) {}

  async get(): Promise<string> {
    if (this.token && this.now() < this.expiresAt) return this.token;
    // Concurrent requests share one refresh.
    this.pending ??= this.refresh().finally(() => (this.pending = null));
    return this.pending;
  }

  /** Forgets the token (IGDB said 401: it was revoked or expired early). */
  invalidate(): void {
    this.token = null;
  }

  private async refresh(): Promise<string> {
    const url =
      'https://id.twitch.tv/oauth2/token' +
      `?client_id=${encodeURIComponent(this.clientId())}` +
      `&client_secret=${encodeURIComponent(this.clientSecret())}` +
      '&grant_type=client_credentials';
    const res = await this.fetch(url, { method: 'POST' });
    if (!res.ok) throw new Error(`twitch token ${res.status}`);
    const body = (await res.json()) as { access_token?: string; expires_in?: number };
    if (!body.access_token) throw new Error('twitch token: no access_token');
    this.token = body.access_token;
    this.expiresAt = this.now() + Math.max(0, (body.expires_in ?? 3600) - 60) * 1000;
    return this.token;
  }
}

/** Runs an Apicalypse query on /v4/games, retrying once with a fresh token on 401. */
/**
 * IGDB answers at most 4 requests a second (and 8 open at once); past that
 * it says 429. A game opened asks for several things at once (details,
 * time to beat, similar, originals), and a function just woken up also
 * builds its dictionary: each instance keeps its requests inside the limit
 * instead of failing them.
 */
export class IgdbGate {
  private starts: number[] = [];
  private open = 0;
  private waiting: Array<() => void> = [];

  constructor(
    private readonly perSecond = 4,
    private readonly maxOpen = 8,
    private readonly now: () => number = Date.now,
  ) {}

  /** Runs [task] once a place is free. */
  async run<T>(task: () => Promise<T>): Promise<T> {
    await this.enter();
    try {
      return await task();
    } finally {
      this.open--;
      this.wake();
    }
  }

  private async enter(): Promise<void> {
    for (;;) {
      const t = this.now();
      this.starts = this.starts.filter((s) => t - s < 1000);
      if (this.open < this.maxOpen && this.starts.length < this.perSecond) {
        this.starts.push(t);
        this.open++;
        return;
      }
      const wait = this.starts.length >= this.perSecond ? 1000 - (t - this.starts[0]) + 5 : 0;
      await new Promise<void>((resolve) => {
        if (wait > 0) setTimeout(resolve, wait);
        else this.waiting.push(resolve);
      });
    }
  }

  private wake(): void {
    const next = this.waiting.shift();
    if (next) next();
  }
}

const gate = new IgdbGate();

const pause = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

export async function queryGames(
  fetch: Fetch,
  token: TwitchToken,
  clientId: string,
  body: string,
  endpoint = 'games',
  through: IgdbGate = gate,
): Promise<Record<string, unknown>[]> {
  for (let attempt = 0; attempt < 3; attempt++) {
    const res = await through.run(async () =>
      fetch(`https://api.igdb.com/v4/${endpoint}`, {
        method: 'POST',
        headers: {
          'Client-ID': clientId,
          Authorization: `Bearer ${await token.get()}`,
          Accept: 'application/json',
          'Content-Type': 'text/plain',
        },
        body,
      }),
    );
    if (res.status === 401 && attempt === 0) {
      token.invalidate();
      continue;
    }
    // Too many at once (another instance) or a hiccup: once more, a moment later.
    if ((res.status === 429 || res.status >= 500) && attempt < 2) {
      await pause(350 * (attempt + 1));
      continue;
    }
    if (!res.ok) throw new Error(`igdb ${res.status}: ${(await res.text()).slice(0, 200)}`);
    const json = await res.json();
    if (Array.isArray(json)) return json as Record<string, unknown>[];
    // A count comes alone ({ count: 412 }), not in a list.
    return json && typeof json === 'object' ? [json as Record<string, unknown>] : [];
  }
  throw new Error('igdb: unauthorized');
}
