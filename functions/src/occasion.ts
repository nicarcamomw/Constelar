/**
 * The times of the year Explorar and Buscar know: what in IGDB and in TMDB
 * belongs to each. The app says which one it is (it knows the phone's date);
 * here it only becomes ids.
 *
 * Neither service has a filter for this, only keywords people have put on
 * titles. They're asked for by name, never written here as numbers: a name
 * that doesn't exist there is simply left out.
 */

export type Occasion = 'christmas' | 'newyear' | 'valentine' | 'halloween';

export const OCCASIONS = new Set<Occasion>(['christmas', 'newyear', 'valentine', 'halloween']);

/** The request's occasion: null for none, undefined for one unknown. */
export function parseOccasion(raw: string | undefined): Occasion | null | undefined {
  const o = raw?.trim() || null;
  if (o === null) return null;
  return OCCASIONS.has(o as Occasion) ? (o as Occasion) : undefined;
}

/**
 * What an occasion is in IGDB: any of its keywords, its themes, or a word
 * in the name (few people put keywords on games, and "Christmas" in the
 * name says it as well).
 */
export const OCCASION_GAMES: Record<Occasion, { keywords: string[]; themes?: number[]; names?: string[] }> = {
  christmas: {
    keywords: ['christmas', 'christmas-tree', 'santa-claus', 'santa', 'xmas'],
    names: ['christmas', 'xmas', 'santa claus'],
  },
  // Little is about the night itself: what's played with company.
  newyear: { keywords: ['new-year', 'new-years-eve', 'fireworks'], themes: [40], names: ['new year'] },
  // Theme 44 is romance.
  valentine: { keywords: ['valentines-day', 'dating-sim', 'love-story'], themes: [44], names: ['valentine'] },
  // Theme 19 is horror.
  halloween: {
    keywords: ['halloween', 'trick-or-treat', 'trick-or-treating', 'jack-o-lantern'],
    themes: [19],
    names: ['halloween'],
  },
};

/** The occasions' share of the keyword slugs looked up in IGDB. */
export const OCCASION_SLUGS = [...new Set(Object.values(OCCASION_GAMES).flatMap((o) => o.keywords))];

/** Erotic games carry these keywords and names too: never in a festive row. */
const EROTIC = 42;

/** IGDB's conditions for [occasion], to be joined with the others. */
export function occasionWhere(occasion: Occasion, keywordIds: Map<string, number>): string[] {
  const o = OCCASION_GAMES[occasion];
  const any: string[] = [];
  const kws = o.keywords.map((k) => keywordIds.get(k)).filter((n): n is number => n !== undefined);
  if (kws.length) any.push(`keywords = (${kws.join(',')})`);
  if (o.themes?.length) any.push(`themes = (${o.themes.join(',')})`);
  for (const n of o.names ?? []) any.push(`name ~ *"${n}"*`);
  return [`(${any.join(' | ')})`, `(themes = null | themes != (${EROTIC}))`];
}

/** What an occasion is in TMDB: any title with one of these keywords. */
export const OCCASION_MOVIES: Record<Occasion, string[]> = {
  christmas: ['christmas', 'christmas eve', 'santa claus'],
  newyear: ["new year's eve", "new year's day", 'new year'],
  valentine: ["valentine's day", 'romcom', 'romantic comedy', 'love at first sight'],
  halloween: ['halloween', 'trick or treating', 'haunted house'],
};

/** The id of the keyword called exactly [name] in a TMDB keyword search. */
export function keywordNamed(raw: unknown, name: string): number | null {
  const rows = (raw as { results?: unknown })?.results;
  if (!Array.isArray(rows)) return null;
  for (const r of rows as Record<string, unknown>[]) {
    if (typeof r?.id === 'number' && typeof r.name === 'string' && r.name.trim().toLowerCase() === name) return r.id;
  }
  return null;
}

/** The keyword ids of a title: TMDB names the list differently per kind. */
export function keywordIdsOf(raw: unknown): number[] {
  const body = raw as { keywords?: unknown; results?: unknown };
  const rows = Array.isArray(body?.keywords) ? body.keywords : Array.isArray(body?.results) ? body.results : [];
  return (rows as Record<string, unknown>[]).map((k) => k?.id).filter((n): n is number => typeof n === 'number');
}
