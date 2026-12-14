/**
 * Games and the movies or series made from them, matched strictly: a
 * wrong one is worse than none. Two locks, both needed:
 *
 *  - TMDB must say the title is "based on video game" (its keyword), so
 *    Spider-Man's movies never show up for Spider-Man's game, nor The
 *    Witcher's series (from the books) for The Witcher's game.
 *  - The names must truly match: the same name, the same name without its
 *    number ("Resident Evil 4" → "Resident Evil"), the game's franchise,
 *    or that name followed by more words ("Halo" → "Halo Legends"). Never
 *    a name merely inside another.
 *
 * Pure: the handlers feed it what TMDB and IGDB answer.
 */

/** TMDB's keyword for adaptations of games (its id, and its name). */
export const BASED_ON_GAME_ID = 41645;
const BASED_ON_GAME = 'based on video game';

/** Too few votes is a fan film, a short or a stub nobody saw. */
export const MIN_VOTES = 20;

/** An original game needs some players behind it to be the one meant. */
export const MIN_RATINGS = 10;

/** How many to show, at most. */
export const MAX_SHOWN = 6;

const LEADING = /^(the|a|an) /;
// Spanish and English "the movie"/"the series" endings, as titles carry them.
const TRAILING = / (the movie|movie|the series|la pelicula|pelicula|el filme|la serie)$/;
const ROMAN = '(?:i{1,3}|iv|v|vi{1,3}|ix|x|xi{1,3}|xiv|xv|xvi{1,3})';
const SEQUEL = new RegExp(
  ` (?:\\d{1,4}|${ROMAN}|(?:part|parte|chapter|episode|vol|volume) (?:\\d{1,3}|${ROMAN}|one|two|three))$`,
);
const EDITION = / (?:remastered|remake|hd|definitive edition|complete edition|game of the year edition|goty)$/;

/** A name, bare: lowercase, no accents nor punctuation, no "The" in front
 * nor "Movie" behind. Letters of every script stay. */
export function bare(name: string): string {
  let s = name
    .normalize('NFKD')
    // Latin accents go ("pokémon" is "pokemon"); kana keep their marks.
    .replace(/[\u0300-\u036f]/g, '')
    .normalize('NFC')
    .toLowerCase()
    .replace(/&/g, ' and ')
    .replace(/['’`´]/g, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
  s = s.replace(LEADING, '');
  for (let prev = ''; prev !== s; ) {
    prev = s;
    s = s.replace(TRAILING, '');
  }
  return s.trim();
}

/** The name without its number or edition ("Halo 3" → "halo"). */
export function withoutSequel(bareName: string): string {
  let s = bareName;
  for (let prev = ''; prev !== s; ) {
    prev = s;
    s = s.replace(SEQUEL, '').replace(EDITION, '');
  }
  return s.trim();
}

/** A title's parts, each bare: "Lara Croft: Tomb Raider" → the whole,
 * "lara croft", "tomb raider". */
export function segments(title: string): string[] {
  const parts = [title, ...title.split(/\s*[:|]\s*|\s+[-–—]\s+/)];
  return [...new Set(parts.map(bare).filter((s) => s.length > 0))];
}

/** A name long enough to stand for a title. "Up" or "Ib" can't. */
const usable = (s: string) => s.length >= 3 && !/^\d+$/.test(s);

/** Long enough to stand in front of more words: "halo …", never "it …". */
const prefixable = (s: string) => s.length >= 4 && !/^\d+$/.test(s);

const startsWith = (title: string, name: string) => prefixable(name) && title.startsWith(`${name} `);

/** What a game is called, every way it counts. */
export interface GameNames {
  /** Its whole name and its first part ("uncharted 4"), as they are. */
  exact: string[];
  /** The same without numbers, and its franchises and series. */
  loose: string[];
  /** Its franchises and series alone: only these may stand in front of
   * more words ("Halo" → "Halo Legends"). A game's own name never does:
   * "Uncharted" isn't "Uncharted Waters". */
  families: string[];
}

export function gameNames(name: string, franchises: string[] = []): GameNames {
  const exact = segments(name).slice(0, 2).filter(usable);
  const families = new Set<string>();
  for (const f of franchises) {
    const b = bare(f);
    families.add(b);
    families.add(withoutSequel(b));
  }
  const loose = new Set([...exact.map(withoutSequel), ...families]);
  return { exact, loose: [...loose].filter(usable), families: [...families].filter(prefixable) };
}

/**
 * How well a TMDB title matches a game: 0 the same name, 1 the same
 * series or franchise, null not at all.
 */
export function titleTier(titles: (string | null | undefined)[], game: GameNames): 0 | 1 | null {
  let best: 0 | 1 | null = null;
  for (const t of titles) {
    if (!t) continue;
    for (const seg of segments(t)) {
      if (game.exact.includes(seg)) return 0;
      if (game.loose.includes(seg) || game.loose.includes(withoutSequel(seg))) best = 1;
      else if (game.families.some((f) => startsWith(seg, f))) best = 1;
    }
  }
  return best;
}

/** Whether TMDB's keywords (movie: {keywords}, series: {results}) say it
 * comes from a game. */
export function basedOnGame(raw: unknown): boolean {
  const r = (raw ?? {}) as { keywords?: unknown; results?: unknown };
  const list = Array.isArray(r.keywords) ? r.keywords : Array.isArray(r.results) ? r.results : [];
  return (list as { id?: unknown; name?: unknown }[]).some(
    (k) => k?.id === BASED_ON_GAME_ID || (typeof k?.name === 'string' && k.name.trim().toLowerCase() === BASED_ON_GAME),
  );
}

/** What to search TMDB for: the game's first part, it without its
 * number, then its franchises; at most three. */
export function searchNames(game: GameNames): string[] {
  const first = game.exact[game.exact.length - 1] ?? '';
  return [...new Set([first, withoutSequel(first), ...game.families])].filter(usable).slice(0, 3);
}

/**
 * How well an IGDB game matches what a movie is called: 0 the same name,
 * 1 the same series ("Uncharted" → "Uncharted 2") or franchise, null not
 * at all.
 */
export function gameTier(game: { name: string; franchises: string[] }, movieTitles: (string | null | undefined)[]): 0 | 1 | null {
  const movie = new Set<string>();
  for (const t of movieTitles) if (t) for (const s of segments(t)) if (usable(s)) movie.add(s);
  if (movie.size === 0) return null;
  const parts = segments(game.name).slice(0, 2);
  if (parts.some((p) => movie.has(p))) return 0;
  const looseMovie = new Set([...movie].map(withoutSequel).filter(usable));
  if (parts.some((p) => looseMovie.has(withoutSequel(p)))) return 1;
  // Its franchise: the same name, or the movie's name begins with it
  // ("Super Mario" for "The Super Mario Bros. Movie").
  for (const f of game.franchises) {
    const b = bare(f);
    if (!usable(b)) continue;
    if (looseMovie.has(b) || looseMovie.has(withoutSequel(b))) return 1;
    for (const m of movie) if (startsWith(m, b)) return 1;
  }
  return null;
}
