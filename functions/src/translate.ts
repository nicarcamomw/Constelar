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
}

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
    // The text's own hash: an edited summary is translated again.
    const key = `${lang}-${createHash('sha1').update(text).digest('hex')}`;
    const known = this.memory.get(key);
    if (known) return known;
    const stored = await this.store?.get(key).catch(() => null);
    if (stored) {
      this.memory.set(key, stored, 7 * 86400);
      return stored;
    }
    const out = await this.ask(text, lang);
    if (out) {
      this.memory.set(key, out, 7 * 86400);
      await this.store?.set(key, out).catch(() => {});
    }
    return out;
  }

  private async ask(text: string, lang: string): Promise<string | null> {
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
      body: JSON.stringify({ q: text.slice(0, 4000), source: 'en', target: lang, format: 'text' }),
    });
    // Refused: the next one asks for a new token.
    if (res.status === 401 && this.token === token) this.token = null;
    if (!res.ok) throw new Error(`translate ${res.status}: ${(await res.text()).slice(0, 200)}`);
    const body = (await res.json()) as { data?: { translations?: { translatedText?: string }[] } };
    const out = body.data?.translations?.[0]?.translatedText;
    return typeof out === 'string' && out.trim() ? out : null;
  }
}
