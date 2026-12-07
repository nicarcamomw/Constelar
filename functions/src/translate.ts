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

/** An access token for Google APIs: the metadata server's, in Cloud Functions. */
export type TokenSource = () => Promise<string>;

export const metadataToken =
  (fetch: Fetch): TokenSource =>
  async () => {
    const res = await fetch('http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token', {
      headers: { 'Metadata-Flavor': 'Google' },
    });
    if (!res.ok) throw new Error(`metadata token ${res.status}`);
    const body = (await res.json()) as { access_token?: string };
    if (!body.access_token) throw new Error('metadata token: none');
    return body.access_token;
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
      // Metadata tokens last an hour; take a fresh one well before.
      this.token = { value: await this.tokenSource(), until: this.now() + 30 * 60 * 1000 };
    }
    const res = await this.fetch('https://translation.googleapis.com/language/translate/v2', {
      method: 'POST',
      headers: { Authorization: `Bearer ${this.token.value}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ q: text.slice(0, 4000), source: 'en', target: lang, format: 'text' }),
    });
    if (!res.ok) throw new Error(`translate ${res.status}: ${(await res.text()).slice(0, 200)}`);
    const body = (await res.json()) as { data?: { translations?: { translatedText?: string }[] } };
    const out = body.data?.translations?.[0]?.translatedText;
    return typeof out === 'string' && out.trim() ? out : null;
  }
}
