/**
 * Searches that forgive typing: "holow nite" finds Hollow Knight, "zelda
 * breth" finds Breath of the Wild, "interestelar" finds Interstellar.
 *
 * IGDB and TMDB only find what's spelled right. When nothing they answer
 * looks like what was typed, the words are compared with the best known
 * titles (a dictionary of the most rated games, movies and series), letter
 * by letter and by how they sound, and the closest one is searched instead.
 * Only a close match corrects: a wrong correction is worse than none.
 *
 * Pure, but for the dictionary's cache.
 */

/** A known title, and how known it is (more votes, more likely meant). */
export interface Known {
  title: string;
  /** Its name in its own language, when it differs. */
  original?: string | null;
  votes: number;
}

/** How close a title must be to correct the search: 0..1. */
export const CORRECT_AT = 0.78;

/** A result this close to the words means the search already found it. */
export const FOUND_AT = 0.8;

// Words that say little: "the", "of" and their Spanish twins.
const STOP = new Set(['the', 'of', 'a', 'an', 'and', 'de', 'del', 'la', 'el', 'los', 'las', 'y', 'en', 'to', 'in']);

const ROMAN: Record<string, string> = {
  ii: '2', iii: '3', iv: '4', v: '5', vi: '6', vii: '7', viii: '8', ix: '9', x: '10',
  xi: '11', xii: '12', xiii: '13', xiv: '14', xv: '15', xvi: '16',
};

/** The words of a title, bare: lowercase, no accents nor punctuation, and
 * numbers as digits ("VII" is "7"). */
export function words(s: string): string[] {
  const bare = s
    .normalize('NFKD')
    .replace(/[̀-ͯ]/g, '')
    .normalize('NFC')
    .toLowerCase()
    .replace(/&/g, ' and ')
    .replace(/['’`´]/g, '')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
  return bare ? bare.split(' ').map((w) => ROMAN[w] ?? w) : [];
}

/** The words that matter; all of them if none does ("The It"). */
function keyWords(all: string[]): string[] {
  const kept = all.filter((w) => !STOP.has(w));
  return kept.length > 0 ? kept : all;
}

/** How a word sounds, roughly: "knight", "nite" and "nigth" all "nit";
 * "vida" and "bida" alike (b and v sound the same in Spanish). */
export function sound(w: string): string {
  let s = w
    .replace(/^(kn|gn|pn)/, 'n')
    .replace(/^wr/, 'r')
    .replace(/ph/g, 'f')
    .replace(/ck/g, 'k')
    .replace(/qu/g, 'k')
    .replace(/gh/g, '')
    .replace(/c(?=[eiy])/g, 's')
    .replace(/c/g, 'k')
    .replace(/x/g, 'ks')
    .replace(/z/g, 's')
    .replace(/y/g, 'i')
    .replace(/v/g, 'b')
    .replace(/(?<=.)h/g, '');
  s = s.replace(/(.)\1+/g, '$1');
  // A silent e at the end ("nite", "rune") once the word is long enough.
  if (s.length > 3) s = s.replace(/e$/, '');
  return s;
}

/** Letters to change, add, drop or swap to turn one word into the other. */
export function distance(a: string, b: string): number {
  if (a === b) return 0;
  const m = a.length;
  const n = b.length;
  if (m === 0) return n;
  if (n === 0) return m;
  let prev2: number[] = [];
  let prev = Array.from({ length: n + 1 }, (_, j) => j);
  for (let i = 1; i <= m; i++) {
    const cur = [i];
    for (let j = 1; j <= n; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1;
      let d = Math.min(prev[j]! + 1, cur[j - 1]! + 1, prev[j - 1]! + cost);
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) d = Math.min(d, prev2[j - 2]! + 1);
      cur.push(d);
    }
    prev2 = prev;
    prev = cur;
  }
  return prev[n]!;
}

const ratio = (a: string, b: string) => 1 - distance(a, b) / Math.max(a.length, b.length);

/** How alike two words are, 0..1. [partial]: the word may still be being
 * typed ("kni" for "knight"). */
export function wordLikeness(typed: string, known: string, partial = false): number {
  if (typed === known) return 1;
  // Short words and numbers must be right: "2" is not "3", "it" not "at".
  if (typed.length <= 2 || known.length <= 2 || /^\d+$/.test(typed) || /^\d+$/.test(known)) {
    return partial && typed.length >= 1 && known.startsWith(typed) && !/^\d+$/.test(typed) ? 0.9 : 0;
  }
  if (partial && typed.length >= 3 && known.startsWith(typed)) return 1;
  const letters = ratio(typed, known);
  const st = sound(typed);
  const sk = sound(known);
  const sounds = st.length > 0 && sk.length > 0 ? ratio(st, sk) * 0.96 : 0;
  return Math.max(letters, sounds);
}

/**
 * How well what was typed matches a title, 0..1: each typed word against
 * its closest word in the title, a little less for titles with many words
 * more. Written together or apart counts the same ("spiderman").
 */
export function likeness(typed: string, title: string): number {
  const t = keyWords(words(typed));
  const k = keyWords(words(title));
  if (t.length === 0 || k.length === 0) return 0;
  let sum = 0;
  const used = new Set<number>();
  t.forEach((w, i) => {
    let best = 0;
    let at = -1;
    k.forEach((kw, j) => {
      const s = wordLikeness(w, kw, i === t.length - 1);
      if (s > best || (s === best && at >= 0 && used.has(at) && !used.has(j))) {
        best = s;
        at = j;
      }
    });
    if (at >= 0) used.add(at);
    sum += best;
  });
  const extra = Math.max(0, k.length - used.size);
  const byWords = (sum / t.length) * (1 - 0.04 * Math.min(extra, 5));
  // Written together or apart ("spiderman", "spider man").
  const joined = t.length !== k.length ? ratio(t.join(''), k.join('')) : 0;
  const score = Math.max(byWords, joined);
  // A number typed is meant: "resident evil 3" is never Resident Evil 4.
  const numbers = new Set(k.filter((w) => /^\d+$/.test(w)));
  return t.every((w) => !/^\d+$/.test(w) || numbers.has(w)) ? score : Math.min(score, 0.5);
}

/** The best of a title's names for what was typed. */
function likenessOf(typed: string, k: Known): { score: number; name: string } {
  const own = likeness(typed, k.title);
  const original = k.original ? likeness(typed, k.original) : 0;
  return original > own ? { score: original, name: k.original! } : { score: own, name: k.title };
}

/** Whether a search's own results already hold what was typed. */
export function found(typed: string, titles: (string | null | undefined)[]): boolean {
  return titles.some((t) => !!t && likeness(typed, t) >= FOUND_AT);
}

/**
 * The known title meant by [typed], if one is close enough and isn't
 * simply what was typed: its name to search, and how sure (0..1).
 */
export function correct(typed: string, known: readonly Known[]): { title: string; score: number } | null {
  const t = keyWords(words(typed));
  if (t.join('').length < 3) return null;
  let best: { title: string; score: number; rank: number } | null = null;
  for (const k of known) {
    const { score, name } = likenessOf(typed, k);
    if (score < CORRECT_AT) continue;
    // Among close ones, the better known wins a little.
    const rank = score + 0.02 * Math.log10(1 + Math.max(0, k.votes));
    if (!best || rank > best.rank) best = { title: name, score, rank };
  }
  if (!best) return null;
  // Typed just so already: nothing to correct ("final fantasy 7" still
  // becomes "Final Fantasy VII", which the search may find better).
  const plain = (s: string) => s.toLowerCase().replace(/\s+/g, ' ').trim();
  if (plain(best.title) === plain(typed)) return null;
  return { title: best.title, score: Math.round(best.score * 100) / 100 };
}

/**
 * A dictionary of known titles, built once in a while and shared: asked
 * while it's being built, it waits [wait] ms at most, then goes without
 * (and the next search has it).
 */
export class Dictionary {
  private list: Known[] | null = null;
  private builtAt = 0;
  private building: Promise<Known[]> | null = null;

  constructor(
    private readonly build: () => Promise<Known[]>,
    private readonly keepMs = 24 * 3600 * 1000,
    private readonly now: () => number = Date.now,
  ) {}

  async get(wait: number): Promise<Known[] | null> {
    if (this.list && this.now() - this.builtAt < this.keepMs) return this.list;
    this.building ??= this.build()
      .then((list) => {
        this.list = list;
        this.builtAt = this.now();
        return list;
      })
      .finally(() => (this.building = null));
    // A failed build leaves the old list, if any.
    const fallback = this.list;
    return Promise.race([
      this.building.catch(() => fallback),
      new Promise<Known[] | null>((done) => {
        const t = setTimeout(() => done(fallback), wait);
        (t as { unref?: () => void }).unref?.();
      }),
    ]);
  }
}
