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
 * number); `tr`, in the asked language. `es`, its stops in Spanish put by
 * hand, as in Find: with them nobody is asked, nor paid. */
export interface Way {
  id: string;
  name?: string;
  stops: string[];
  es?: string[];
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

/** [name] put by hand for [lang], if it is: [es], its Spanish one. */
const byHand = (name: string, es: string | undefined, lang: string): string | undefined =>
  es !== undefined && (es === name || lang.startsWith('es')) ? es : undefined;

/** [guide] without what's only for us: the names put by hand. */
export const shown = (guide: Guide): Guide => ({
  ...guide,
  ...(guide.ways ? { ways: guide.ways.map(({ es: _, ...w }) => w) } : {}),
  ...Object.fromEntries(FINDS.filter((k) => guide[k]).map((k) => [k, guide[k]!.map(({ es: _, ...f }) => f)])),
});

/** [told], if the machine ate the capital [name] begins with, with it again,
 * and without the full stop it puts where there's none; [name] itself when
 * nothing else changed ("isshin ashina"). */
const tidy = (name: string, said: string): string => {
  const told = said.endsWith('.') && !said.endsWith('..') && !name.endsWith('.') ? said.slice(0, -1) : said;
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
  // A game's ways share many of their stops: each name is asked once, and
  // only if it isn't put by hand.
  const all = [
    ...(guide.ways ?? []).flatMap((w) => w.stops.map((n, i) => ({ n, es: w.es?.[i] }))),
    ...FINDS.flatMap((k) => guide[k] ?? []),
  ].filter(({ n }) => n);
  const names = [...new Set(all.filter(({ n, es }) => byHand(n, es, lang) === undefined).map(({ n }) => n))];
  const [told, stops] = await Promise.all([
    feats.length ? translate(feats.map((f) => f.d), lang).catch(() => null) : [],
    names.length ? translate(names, lang).catch(() => null) : [],
  ]);
  const of = new Map(names.map((n, i) => [n, tidy(n, stops?.[i] ?? n)]));
  const say = (n: string, es?: string) => byHand(n, es, lang) ?? of.get(n) ?? n;
  const out = shown(guide);
  return {
    guide: {
      ...out,
      ...(guide.feats ? { feats: told ? feats.map((f, i) => ({ ...f, d: told[i] })) : feats } : {}),
      // The machine didn't answer: the names stay as they were.
      ...(stops && out.ways
        ? { ways: out.ways.map((w, i) => ({ ...w, tr: w.stops.map((n, j) => say(n, guide.ways![i].es?.[j])) })) }
        : {}),
      ...Object.fromEntries(
        FINDS.filter((k) => stops && out[k]).map((k) => [k, out[k]!.map((f, i) => ({ ...f, tr: say(f.n, guide[k]![i].es) }))]),
      ),
      lang: told && feats.length ? lang : 'en',
    },
    whole: told !== null && stops !== null,
  };
}
