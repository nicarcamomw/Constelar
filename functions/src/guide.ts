import { readFile } from 'node:fs/promises';
import { join } from 'node:path';

/** An achievement: `t` its metal (p, g, s, b), `s` of the story, `m` can be
 * missed, `at` the stop that gives it, `x` the expansion it's from, `r` how
 * many of its players have it (0–100). */
export interface Feat {
  id: string;
  n: string;
  d: string;
  t?: string;
  s?: 1;
  m?: 1;
  at?: number;
  x?: string;
  r?: number;
}

/** One way through the game: its stops in order ('' has no name, only its
 * number); `tr`, in the asked language. */
export interface Way {
  id: string;
  name?: string;
  stops: string[];
  tr?: string[];
}

export interface Guide {
  ways?: Way[];
  /** PlayStation's. */
  feats?: Feat[];
  /** Steam's own list (steam_feats.ts). */
  steam?: Feat[];
  /** What all of them take. */
  full?: { hours?: [number, number]; runs?: number };
  /** The language the achievements are told in. */
  lang?: string;
}

/** A game's guide by its IGDB id; null when there's none. */
export type Guides = (id: number) => Promise<Guide | null>;

/**
 * The guides beside the code (functions/guias/<id>.json): the deploy takes
 * them out of functions/guias.enc with the secret GUIAS_KEY. Without it
 * there are none, and the app offers none.
 */
export const guidesIn =
  (dir: string): Guides =>
  async (id) => {
    if (!Number.isSafeInteger(id) || id <= 0) return null;
    try {
      return JSON.parse(await readFile(join(dir, `${id}.json`), 'utf8')) as Guide;
    } catch (err) {
      if ((err as { code?: string }).code === 'ENOENT') return null;
      throw err;
    }
  };

/** Many short texts at once, in their order; null when they can't be had. */
export type TranslateList = (texts: string[], lang: string) => Promise<string[] | null>;

/**
 * [guide] told in [lang]: what each achievement asks, and the stops' names
 * beside the official ones. `whole` is false if something stayed in English.
 */
export async function tellIn(
  guide: Guide,
  lang: string,
  translate: TranslateList,
): Promise<{ guide: Guide; whole: boolean }> {
  const feats = guide.feats ?? [];
  // A game's ways share many of their stops: each name is asked once.
  const names = [...new Set((guide.ways ?? []).flatMap((w) => w.stops).filter(Boolean))];
  const [told, stops] = await Promise.all([
    feats.length ? translate(feats.map((f) => f.d), lang).catch(() => null) : [],
    names.length ? translate(names, lang).catch(() => null) : [],
  ]);
  const of = new Map(names.map((n, i) => [n, stops?.[i] ?? n]));
  return {
    guide: {
      ...guide,
      ...(guide.feats ? { feats: told ? feats.map((f, i) => ({ ...f, d: told[i] })) : feats } : {}),
      ...(guide.ways
        ? { ways: stops ? guide.ways.map((w) => ({ ...w, tr: w.stops.map((n) => of.get(n) ?? n) })) : guide.ways }
        : {}),
      lang: told && feats.length ? lang : 'en',
    },
    whole: told !== null && stops !== null,
  };
}
