/**
 * Game summaries in the app's language. IGDB writes only in English, so
 * /game?lang=es asks Google Cloud Translation (v2) for the rest, with the
 * function's own service account: no key to keep. Each translation is kept
 * in memory and, when a store is given, in Firestore, so a summary is
 * translated once and not again on every cold start.
 *
 * Needs the Cloud Translation API turned on in the Google Cloud project.
 * Until it is, or if anything fails, the summary stays in English and the
 * app says so.
 */
import { createHash } from 'node:crypto';

import { TtlCache } from './cache.js';
import type { Fetch } from './igdb.js';

/** Where translations are kept between instances (Firestore in production). */
export interface TranslationStore {
  get(key: string): Promise<string | null>;
  set(key: string, text: string): Promise<void>;
  /** Counts [letters] in [month] if with them it stays within [most]; whether
   * it did. Negative, they're given back. */
  spend?(month: string, letters: number, most: number): Promise<boolean>;
}

/** What's asked of Google in a month, in letters: it gives 500,000 free and
 * charges the rest. Past this, what's new stays in English until the next. */
const MOST_A_MONTH = 450_000;

/** The languages the app speaks, besides English. */
export const TRANSLATED = new Set(['es', 'ja']);

/** An access token for Google APIs (the metadata server's, in Cloud
 * Functions), and how many seconds it has left. */
export type TokenSource = () => Promise<{ value: string; seconds: number }>;

export const metadataToken =
  (fetch: Fetch): TokenSource =>
  async () => {
    const res = await fetch('http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token', {
      headers: { 'Metadata-Flavor': 'Google' },
    });
    if (!res.ok) throw new Error(`metadata token ${res.status}`);
    const body = (await res.json()) as { access_token?: string; expires_in?: number };
    if (!body.access_token) throw new Error('metadata token: none');
    return { value: body.access_token, seconds: body.expires_in ?? 0 };
  };

/** The longest piece of text asked in one go (Google advises under 5,000). */
const PIECE = 4000;

/** The most texts Google takes in one go is 128. */
const MOST_AT_ONCE = 100;

/** [text] in pieces of at most [PIECE], cut where a paragraph ends, else a sentence, else a word. */
export function pieces(text: string): string[] {
  const out: string[] = [];
  let rest = text;
  while (rest.length > PIECE) {
    const head = rest.slice(0, PIECE);
    const cut = [head.lastIndexOf('\n') + 1, head.lastIndexOf('. ') + 1, head.lastIndexOf(' ') + 1].find((n) => n > PIECE / 2) ?? PIECE;
    out.push(rest.slice(0, cut).trim());
    rest = rest.slice(cut).trim();
  }
  out.push(rest);
  return out.length > 1 ? out.filter(Boolean) : out;
}

export class Translator {
  private readonly memory = new TtlCache<string>(5000);
  private token: { value: string; until: number } | null = null;

  constructor(
    private readonly fetch: Fetch,
    private readonly tokenSource: TokenSource,
    private readonly store: TranslationStore | null = null,
    private readonly now: () => number = Date.now,
  ) {}

  /**
   * [text] (English) in [lang], or null when it can't be had: an unknown
   * language, or the API off or failing.
   */
  async translate(text: string, lang: string): Promise<string | null> {
    if (!TRANSLATED.has(lang) || !text.trim()) return null;
    // The text's own hash: an edited summary is translated again. Long ones
    // were once kept cut short: under another name, they're translated whole.
    const parts = pieces(text);
    const key = `${lang}-${createHash('sha1').update(text).digest('hex')}${parts.length > 1 ? '-w' : ''}`;
    const known = this.memory.get(key);
    if (known) return known;
    const stored = await this.store?.get(key).catch(() => null);
    if (stored) {
      this.memory.set(key, stored, 7 * 86400);
      return stored;
    }
    const out = await this.within(parts, () => this.ask(parts, lang));
    if (out) {
      this.memory.set(key, out, 7 * 86400);
      await this.store?.set(key, out).catch(() => {});
    }
    return out;
  }

  /**
   * Many short texts (a game's achievements) in [lang], in their order, kept
   * together: all of them, or null.
   */
  async translateList(texts: string[], lang: string): Promise<string[] | null> {
    if (!TRANSLATED.has(lang) || texts.length === 0) return null;
    const key = `${lang}-${createHash('sha1').update(JSON.stringify(texts)).digest('hex')}-l`;
    const known = this.memory.get(key) ?? (await this.store?.get(key).catch(() => null));
    if (known) {
      this.memory.set(key, known, 7 * 86400);
      return JSON.parse(known) as string[];
    }
    const out = await this.within(texts, () => this.askMany(texts, lang));
    if (!out) return null;
    const text = JSON.stringify(out);
    this.memory.set(key, text, 7 * 86400);
    await this.store?.set(key, text).catch(() => {});
    return out;
  }

  /** Many [texts], in as many goes as it takes. */
  private async askMany(texts: string[], lang: string): Promise<string[] | null> {
    const batches: string[][] = [];
    let size = 0;
    for (const t of texts) {
      if (!batches.length || batches.at(-1)!.length >= MOST_AT_ONCE || size + t.length > PIECE) {
        batches.push([]);
        size = 0;
      }
      batches.at(-1)!.push(t);
      size += t.length;
    }
    // One first: the rest then share its token.
    const first = await this.askAll(batches[0], lang);
    const rest = first ? await Promise.all(batches.slice(1).map((b) => this.askAll(b, lang))) : [null];
    if (!first || !rest.every((r) => r !== null)) return null;
    return [first, ...rest].flat();
  }

  /** [ask], if there are letters left this month for [texts]. What fails isn't charged. */
  private async within<T>(texts: string[], ask: () => Promise<T | null>): Promise<T | null> {
    if (!this.store?.spend) return ask();
    const letters = texts.reduce((n, t) => n + t.length, 0);
    // Google's month is the Pacific's.
    const month = new Date(this.now() - 8 * 3600_000).toISOString().slice(0, 7);
    // Without the count nothing is asked: it could be past it.
    if (!(await this.store.spend(month, letters, MOST_A_MONTH).catch(() => false))) return null;
    const back = () => this.store!.spend!(month, -letters, MOST_A_MONTH).catch(() => false);
    try {
      const out = await ask();
      if (out === null) await back();
      return out;
    } catch (err) {
      await back();
      throw err;
    }
  }

  private async ask(parts: string[], lang: string): Promise<string | null> {
    const out = await this.askAll(parts, lang);
    return out ? out.join(parts.length > 1 ? '\n\n' : '') : null;
  }

  /** Each of [parts], in order: all of them, or null. */
  private async askAll(parts: string[], lang: string): Promise<string[] | null> {
    if (!this.token || this.now() >= this.token.until) {
      // The metadata server hands out the same token until it's about to
      // run out: it may have an hour left or a few minutes, and says which.
      const { value, seconds } = await this.tokenSource();
      this.token = { value, until: this.now() + Math.max(0, seconds - 60) * 1000 };
    }
    const token = this.token;
    const res = await this.fetch('https://translation.googleapis.com/language/translate/v2', {
      method: 'POST',
      headers: { Authorization: `Bearer ${token.value}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ q: parts.length === 1 ? parts[0] : parts, source: 'en', target: lang, format: 'text' }),
    });
    // Refused: the next one asks for a new token.
    if (res.status === 401 && this.token === token) this.token = null;
    if (!res.ok) throw new Error(`translate ${res.status}: ${(await res.text()).slice(0, 200)}`);
    const body = (await res.json()) as { data?: { translations?: { translatedText?: string }[] } };
    const out = parts.map((_, i) => body.data?.translations?.[i]?.translatedText);
    // All of it or nothing: half a story is worse than the original.
    return out.every((t): t is string => typeof t === 'string' && t.trim() !== '') ? out : null;
  }
}
