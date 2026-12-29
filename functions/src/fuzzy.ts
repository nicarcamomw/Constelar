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
 * They also find too much, or too little, of what's half typed: TMDB wants
 * every word there ("los guardianes de" isn't in "Guardianes de la
 * Galaxia"), and both put unknown titles first. So the best known titles
 * that fit ([matches]) join every search's answer, and what's shown is
 * ordered by how well it fits and how known it is ([relevance]).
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

// Words that say little: "the", "of" and their Spanish twins, as written in
// a hurry too ("señor d los").
const STOP = new Set(['the', 'of', 'a', 'an', 'and', 'de', 'del', 'la', 'el', 'los', 'las', 'y', 'en', 'to', 'in', 'd', 'q', 'dl', 'ls']);

// A Map, not an object: an object also answers to "constructor", with a
// function, and a title may hold any word ("Bridge Constructor Portal").
const ROMAN = new Map(Object.entries({
  ii: '2', iii: '3', iv: '4', v: '5', vi: '6', vii: '7', viii: '8', ix: '9', x: '10',
  xi: '11', xii: '12', xiii: '13', xiv: '14', xv: '15', xvi: '16', xvii: '17', xviii: '18', xix: '19', xx: '20',
}));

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
  return bare ? bare.split(' ').map((w) => ROMAN.get(w) ?? w) : [];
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

// Rows reused by every [distance]: a search compares thousands of words,
// and none of them makes a new array.
let rowA = new Int32Array(64);
let rowB = new Int32Array(64);
let rowC = new Int32Array(64);

/** Letters to change, add, drop or swap to turn one word into the other. */
export function distance(a: string, b: string): number {
  if (a === b) return 0;
  const m = a.length;
  const n = b.length;
  if (m === 0) return n;
  if (n === 0) return m;
  if (rowA.length <= n) {
    rowA = new Int32Array(n * 2);
    rowB = new Int32Array(n * 2);
    rowC = new Int32Array(n * 2);
  }
  let prev2 = rowA;
  let prev = rowB;
  let cur = rowC;
  for (let j = 0; j <= n; j++) prev[j] = j;
  for (let i = 1; i <= m; i++) {
    cur[0] = i;
    const ai = a.charCodeAt(i - 1);
    for (let j = 1; j <= n; j++) {
      const bj = b.charCodeAt(j - 1);
      let d = Math.min(prev[j]! + 1, cur[j - 1]! + 1, prev[j - 1]! + (ai === bj ? 0 : 1));
      if (i > 1 && j > 1 && ai === b.charCodeAt(j - 2) && a.charCodeAt(i - 2) === bj) d = Math.min(d, prev2[j - 2]! + 1);
      cur[j] = d;
    }
    const t = prev2;
    prev2 = prev;
    prev = cur;
    cur = t;
  }
  return prev[n]!;
}

const ratio = (a: string, b: string) => 1 - distance(a, b) / Math.max(a.length, b.length);

const isNumber = (w: string) => /^\d+$/.test(w);

/** A title taken apart once: its words that matter, how each sounds, and
 * its numbers. */
interface Parts {
  words: string[];
  sounds: string[];
  joined: string;
  numbers: Set<string>;
}

function partsOf(s: string): Parts {
  const ws = keyWords(words(s));
  return { words: ws, sounds: ws.map(sound), joined: ws.join(''), numbers: new Set(ws.filter(isNumber)) };
}

/** How alike a word still being typed, already with a typo ("intrest"), is
 * to the start of one ("interstellar"). Long enough to tell, and with its
 * first letter right. */
function halfTyped(typed: string, known: string): number {
  if (typed.length < 5 || known.length <= typed.length || typed[0] !== known[0]) return 0;
  let least = typed.length;
  for (let n = typed.length - 1; n <= typed.length + 1; n++) least = Math.min(least, distance(typed, known.slice(0, n)));
  return 1 - least / typed.length;
}

/** "ll" and "y" are one sound in Spanish ("aniyos" for "anillos"), though not
 * in English ("hollow"): they're only taken as one where one word has the
 * first and the other the second. */
function llAsY(a: string, b: string): number {
  if (!(a.includes('ll') && b.includes('y')) && !(a.includes('y') && b.includes('ll'))) return 0;
  return ratio(a.replaceAll('ll', 'y'), b.replaceAll('ll', 'y')) * 0.96;
}

function wordScore(typed: string, typedSound: string, known: string, knownSound: string, partial: boolean): number {
  if (typed === known) return 1;
  // A letter short ("ma" for "max"): likely, among other words that are right.
  if (!partial && typed.length === 2 && known.length === 3 && known.startsWith(typed) && !isNumber(known)) return 0.7;
  // Short words and numbers must be right: "2" is not "3", "it" not "at".
  if (typed.length <= 2 || known.length <= 2 || isNumber(typed) || isNumber(known)) {
    return partial && typed.length >= 1 && known.startsWith(typed) && !isNumber(typed) ? 0.9 : 0;
  }
  if (partial && typed.length >= 3 && known.startsWith(typed)) return 1;
  const letters = Math.max(ratio(typed, known), partial ? halfTyped(typed, known) : 0, llAsY(typed, known));
  // Sounds can't beat letters if even a perfect match of them wouldn't.
  if (letters >= 0.96) return letters;
  const sounds = typedSound.length > 0 && knownSound.length > 0 ? ratio(typedSound, knownSound) * 0.96 : 0;
  return Math.max(letters, sounds);
}

/** How alike two words are, 0..1. [partial]: the word may still be being
 * typed ("kni" for "knight"). */
export function wordLikeness(typed: string, known: string, partial = false): number {
  return wordScore(typed, sound(typed), known, sound(known), partial);
}

/** The most [ratio] can be for two words of these lengths. */
const lengthBound = (a: string, b: string) => 1 - Math.abs(a.length - b.length) / Math.max(a.length, b.length, 1);

/** The most [wordScore] can be, from lengths alone (no less than it is). */
function reach(typed: string, known: string, typedSound: string, knownSound: string, partial: boolean): number {
  // Cases that aren't about distance: let them be scored.
  if (partial || typed.length <= 2 || known.length <= 2) return 1;
  return Math.max(lengthBound(typed, known), 0.96 * lengthBound(typedSound, knownSound));
}

function likenessOfParts(t: Parts, k: Parts): number {
  if (t.words.length === 0 || k.words.length === 0) return 0;
  let sum = 0;
  const used = new Set<number>();
  const last = t.words.length - 1;
  for (let i = 0; i <= last; i++) {
    let best = 0;
    let at = -1;
    for (let j = 0; j < k.words.length; j++) {
      // What lengths alone allow: past the best so far, or it's not compared.
      if (best > 0 && reach(t.words[i]!, k.words[j]!, t.sounds[i]!, k.sounds[j]!, i === last) < best) continue;
      const s = wordScore(t.words[i]!, t.sounds[i]!, k.words[j]!, k.sounds[j]!, i === last);
      if (s > best || (s === best && at >= 0 && used.has(at) && !used.has(j))) {
        best = s;
        at = j;
      }
    }
    if (at >= 0) used.add(at);
    sum += best;
  }
  const extra = Math.max(0, k.words.length - used.size);
  const byWords = (sum / t.words.length) * (1 - 0.04 * Math.min(extra, 5));
  // Written together or apart ("spiderman", "spider man").
  const joined =
    t.words.length !== k.words.length && lengthBound(t.joined, k.joined) > byWords ? ratio(t.joined, k.joined) : 0;
  const score = Math.max(byWords, joined);
  // A number typed is meant: "resident evil 3" is never Resident Evil 4.
  return t.words.every((w) => !isNumber(w) || k.numbers.has(w)) ? score : Math.min(score, 0.5);
}

/**
 * How well what was typed matches a title, 0..1: each typed word against
 * its closest word in the title, a little less for titles with many words
 * more. Written together or apart counts the same ("spiderman").
 */
export function likeness(typed: string, title: string): number {
  return likenessOfParts(partsOf(typed), partsOf(title));
}

/** Each known title taken apart the first time it's compared, and kept as
 * long as the title is: a dictionary's titles are taken apart once. */
const knownParts = new WeakMap<Known, { own: Parts; original: Parts | null }>();

/** The best of a title's names for what was typed. */
function likenessOf(t: Parts, k: Known): { score: number; name: string } {
  let p = knownParts.get(k);
  if (!p) {
    p = { own: partsOf(k.title), original: k.original ? partsOf(k.original) : null };
    knownParts.set(k, p);
  }
  const own = likenessOfParts(t, p.own);
  const original = p.original ? likenessOfParts(t, p.original) : 0;
  return original > own ? { score: original, name: k.original! } : { score: own, name: k.title };
}

/** Whether a search's own results already hold what was typed. */
export function found(typed: string, titles: (string | null | undefined)[]): boolean {
  const t = partsOf(typed);
  return titles.some((title) => !!title && likenessOfParts(t, partsOf(title)) >= FOUND_AT);
}

/**
 * The known title meant by [typed], if one is close enough and isn't
 * simply what was typed: its name to search, and how sure (0..1).
 */
export function correct(typed: string, known: readonly Known[]): { title: string; score: number } | null {
  const t = partsOf(typed);
  if (t.joined.length < 3) return null;
  let best: { title: string; score: number; rank: number } | null = null;
  for (const k of known) {
    const { score, name } = likenessOf(t, k);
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

/** Words a title often starts with, and that are as often left out. */
const ARTICLES = new Set(['the', 'a', 'an', 'el', 'la', 'los', 'las', 'un', 'una']);

/** What was typed without the words that say little ("los guardianes de" is
 * "guardianes"), for a search that wants every word; null if it's the same,
 * or nothing's left to search. */
export function keyPhrase(typed: string): string | null {
  // As typed, accents too: only the words are dropped.
  const all = typed.split(/\s+/).filter(Boolean);
  const kept = all.filter((w) => !words(w).every((x) => STOP.has(x)));
  if (kept.length === all.length || kept.join('').length < 3) return null;
  return kept.join(' ');
}

/** Whether what was typed says enough for a title found by those words, under
 * another of its names, to be the one meant: two whole words that matter. */
export function saysEnough(typed: string): boolean {
  return partsOf(typed).words.filter((w) => w.length >= 3).length >= 2;
}

/** A title as it begins, without its first article: "guardianes de la
 * galaxia" for "Los Guardianes de la Galaxia". */
function opening(s: string): string {
  const all = words(s);
  return (all.length > 1 && ARTICLES.has(all[0]!) ? all.slice(1) : all).join(' ');
}

/**
 * How well a title, by any of its [names], fits what was typed: 2 when it's
 * the title itself, 1 when it starts so, 0.5 when every word that matters
 * starts one of its own, less than 0 (the further, the less alike) when it
 * takes forgiving typos, and null when it isn't what was typed.
 */
export function fitOf(typed: string, names: (string | null | undefined)[]): number | null {
  const start = opening(typed);
  if (!start) return null;
  const t = partsOf(typed);
  let best: number | null = null;
  for (const name of names) {
    if (!name) continue;
    const title = opening(name);
    const bare = (s: string) => s.replaceAll(' ', '');
    let fit: number | null = null;
    if (bare(title) === bare(start)) fit = 2;
    else if (title.startsWith(start)) fit = 1;
    else {
      const k = partsOf(name);
      if (t.words.every((w) => k.words.some((x) => (isNumber(w) ? x === w : x.startsWith(w))))) fit = 0.5;
      else {
        const like = likenessOfParts(t, k);
        if (like >= CORRECT_AT) fit = Math.min(0, (like - 1) * 5);
      }
    }
    if (fit !== null && (best === null || fit > best)) best = fit;
  }
  return best;
}

/**
 * Where a title goes in a search's answer: how well it fits ([fitOf]) plus
 * how known it is (its votes, on a log scale): the famous one first, unless
 * an unknown one fits much better.
 */
export function relevance(fit: number, votes: number): number {
  return fit + Math.log10(1 + Math.max(0, votes));
}

/** The known titles that fit what was typed, the most likely meant first. */
export function matches<K extends Known>(typed: string, known: readonly K[], limit: number): { known: K; fit: number }[] {
  const t = partsOf(typed);
  if (t.joined.length < 3) return [];
  const out: { known: K; fit: number; at: number }[] = [];
  for (const k of known) {
    if (likenessOf(t, k).score < CORRECT_AT) continue;
    const fit = fitOf(typed, [k.title, k.original]);
    if (fit !== null) out.push({ known: k, fit, at: relevance(fit, k.votes) });
  }
  return out
    .sort((a, b) => b.at - a.at)
    .slice(0, limit)
    .map(({ known: k, fit }) => ({ known: k, fit }));
}

/**
 * A dictionary of known titles, built once in a while and shared: asked
 * while it's being built, it waits [wait] ms at most, then goes without
 * (and the next search has it).
 */
export class Dictionary<K extends Known = Known> {
  private list: K[] | null = null;
  private builtAt = 0;
  private building: Promise<K[]> | null = null;

  constructor(
    private readonly build: () => Promise<K[]>,
    private readonly keepMs = 24 * 3600 * 1000,
    private readonly now: () => number = Date.now,
  ) {}

  async get(wait: number): Promise<K[] | null> {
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
      new Promise<K[] | null>((done) => {
        const t = setTimeout(() => done(fallback), wait);
        (t as { unref?: () => void }).unref?.();
      }),
    ]);
  }
}
