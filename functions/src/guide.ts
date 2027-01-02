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

/** Something to find: a kind of collectible (`c`, how many there are), a boss
 * or an ending; `tr`, its name in the asked language. `es`, its Spanish one
 * put by hand where the machine gets it wrong; the same as `n`, a name of its
 * own, kept in every language. */
export interface Find {
  id: string;
  n: string;
  es?: string;
  c?: number;
  tr?: string;
}

export interface Guide {
  ways?: Way[];
  /** PlayStation's. */
  feats?: Feat[];
  /** Steam's own list (steam_feats.ts). */
  steam?: Feat[];
  /** What all of them take. */
  full?: { hours?: [number, number]; runs?: number };
  items?: Find[];
  bosses?: Find[];
  ends?: Find[];
  /** It can be saved by hand; it has a New Game+. */
  saves?: 1;
  again?: 1;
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

const FINDS = ['items', 'bosses', 'ends'] as const;

/** The name put by hand for [lang], if there's one. */
const byHand = (f: Find, lang: string): string | undefined =>
  f.es !== undefined && (f.es === f.n || lang.startsWith('es')) ? f.es : undefined;

/** [told], if the machine ate the capital [name] begins with, with it again;
 * [name] itself when nothing else changed ("isshin ashina"). */
const tidy = (name: string, told: string): string => {
  if (!/^\p{Lu}/u.test(name) || !/^\p{Ll}/u.test(told)) return told;
  return told.toLowerCase() === name.toLowerCase() ? name : told.charAt(0).toUpperCase() + told.slice(1);
};

/**
 * [guide] told in [lang]: what each achievement asks, and the names of the
 * stops and of what there's to find beside the official ones. `whole` is false if something stayed in English.
 */
export async function tellIn(
  guide: Guide,
  lang: string,
  translate: TranslateList,
): Promise<{ guide: Guide; whole: boolean }> {
  const feats = guide.feats ?? [];
  // A game's ways share many of their stops: each name is asked once.
  const finds = FINDS.flatMap((k) => guide[k] ?? []);
  const names = [
    ...new Set([...(guide.ways ?? []).flatMap((w) => w.stops), ...finds.filter((f) => byHand(f, lang) === undefined).map((f) => f.n)].filter(Boolean)),
  ];
  const [told, stops] = await Promise.all([
    feats.length ? translate(feats.map((f) => f.d), lang).catch(() => null) : [],
    names.length ? translate(names, lang).catch(() => null) : [],
  ]);
  const of = new Map(names.map((n, i) => [n, tidy(n, stops?.[i] ?? n)]));
  return {
    guide: {
      ...guide,
      ...(guide.feats ? { feats: told ? feats.map((f, i) => ({ ...f, d: told[i] })) : feats } : {}),
      ...(guide.ways
        ? { ways: stops ? guide.ways.map((w) => ({ ...w, tr: w.stops.map((n) => of.get(n) ?? n) })) : guide.ways }
        : {}),
      ...Object.fromEntries(
        FINDS.filter((k) => stops && guide[k]).map((k) => [
          k,
          guide[k]!.map(({ es: _, ...f }, i) => ({ ...f, tr: byHand(guide[k]![i], lang) ?? of.get(f.n) ?? f.n })),
        ]),
      ),
      lang: told && feats.length ? lang : 'en',
    },
    whole: told !== null && stops !== null,
  };
}
