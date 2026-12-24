/**
 * IMDb's own ratings, from its official non-commercial datasets
 * (https://developer.imdb.com/non-commercial-datasets/): title.ratings.tsv.gz,
 * refreshed by IMDb every day, free and without a key.
 *
 * "Information courtesy of IMDb (https://www.imdb.com). Used with permission."
 *
 * The file has every rated title (about 1.6 million rows, ~8 MB gzipped),
 * sorted by id. It's kept in three typed arrays (~10 bytes a title, ~16 MB)
 * and found by binary search: no database, no key, no daily quota.
 */

import { Readable } from 'node:stream';
import { createGunzip } from 'node:zlib';
import { createInterface } from 'node:readline';

export const RATINGS_URL = 'https://datasets.imdbws.com/title.ratings.tsv.gz';

/** Something that hands over the gzipped file as a stream of bytes. */
export type Download = (url: string) => Promise<Readable>;

export interface ImdbRating {
  rating: number | null;
  votes: number | null;
}

export class ImdbRatings {
  private ids: Uint32Array = new Uint32Array(0);
  /** Rating × 10 (0..100). */
  private ratings: Uint8Array = new Uint8Array(0);
  private votes: Uint32Array = new Uint32Array(0);
  private loadedAt = -Infinity;
  private triedAt = -Infinity;
  private loading: Promise<void> | null = null;

  constructor(
    private readonly download: Download,
    private readonly now: () => number = Date.now,
    /** How long a copy is good for: IMDb refreshes the file daily. */
    private readonly maxAgeMs = 24 * 3600 * 1000,
    /** After a failed download, how long until the next try. */
    private readonly retryMs = 10 * 60 * 1000,
  ) {}

  get size(): number {
    return this.ids.length;
  }

  /** IMDb's rating for tt-id [imdbId], or null if it isn't rated (or the
   * file couldn't be read). Waits at most [waitMs] for a first load. */
  async get(imdbId: string, waitMs = 6000): Promise<ImdbRating | null> {
    const id = parseId(imdbId);
    if (id === null) return null;
    const now = this.now();
    const stale = now - this.loadedAt > this.maxAgeMs;
    if (stale && !this.loading && now - this.triedAt > this.retryMs) {
      this.triedAt = now;
      this.loading = this.load().finally(() => {
        this.loading = null;
      });
      // A failed load keeps the old copy (or none) until the next try.
      this.loading.catch(() => {});
    }
    if (this.ids.length === 0 && this.loading) {
      await Promise.race([this.loading.catch(() => {}), sleep(waitMs)]);
    }
    return this.find(id);
  }

  private find(id: number): ImdbRating | null {
    let lo = 0;
    let hi = this.ids.length - 1;
    while (lo <= hi) {
      const mid = (lo + hi) >>> 1;
      const v = this.ids[mid]!;
      if (v === id) return { rating: this.ratings[mid]! / 10, votes: this.votes[mid]! };
      if (v < id) lo = mid + 1;
      else hi = mid - 1;
    }
    return null;
  }

  /** Downloads and reads the whole file; swaps it in only when complete. */
  async load(): Promise<void> {
    const started = this.now();
    let cap = 2_000_000;
    let ids: Uint32Array = new Uint32Array(cap);
    let ratings: Uint8Array = new Uint8Array(cap);
    let votes: Uint32Array = new Uint32Array(cap);
    let n = 0;
    let sorted = true;
    const source = await this.download(RATINGS_URL);
    const file = createGunzip();
    // A pipe doesn't pass its source's failure on: a download cut halfway
    // would have nobody to hear it, and Node stops the whole instance.
    source.on('error', (err) => file.destroy(err));
    const lines = createInterface({ input: source.pipe(file), crlfDelay: Infinity });
    for await (const line of lines) {
      // tconst \t averageRating \t numVotes
      const tab1 = line.indexOf('\t');
      const tab2 = line.indexOf('\t', tab1 + 1);
      if (tab1 < 0 || tab2 < 0) continue;
      const id = parseId(line.slice(0, tab1));
      const rating = Number(line.slice(tab1 + 1, tab2));
      const count = Number(line.slice(tab2 + 1));
      if (id === null || !Number.isFinite(rating) || !Number.isFinite(count)) continue;
      if (n === cap) {
        cap = Math.ceil(cap * 1.5);
        ids = grow(ids, new Uint32Array(cap));
        ratings = grow(ratings, new Uint8Array(cap));
        votes = grow(votes, new Uint32Array(cap));
      }
      if (n > 0 && id <= ids[n - 1]!) sorted = false;
      ids[n] = id;
      ratings[n] = Math.round(rating * 10);
      votes[n] = Math.min(count, 0xffffffff);
      n++;
    }
    if (n === 0) throw new Error('imdb ratings: empty file');
    ids = ids.slice(0, n);
    ratings = ratings.slice(0, n);
    votes = votes.slice(0, n);
    if (!sorted) [ids, ratings, votes] = sortTogether(ids, ratings, votes);
    this.ids = ids;
    this.ratings = ratings;
    this.votes = votes;
    this.loadedAt = started;
  }
}

/** "tt0245429" → 245429. */
export function parseId(imdbId: string): number | null {
  const m = /^tt(\d{1,10})$/.exec(imdbId.trim());
  if (!m) return null;
  const n = Number(m[1]);
  return n > 0 && n <= 0xffffffff ? n : null;
}

function grow<T extends Uint8Array | Uint32Array>(from: T, to: T): T {
  to.set(from);
  return to;
}

function sortTogether(ids: Uint32Array, ratings: Uint8Array, votes: Uint32Array): [Uint32Array, Uint8Array, Uint32Array] {
  const order = Array.from({ length: ids.length }, (_, i) => i).sort((a, b) => ids[a]! - ids[b]!);
  return [
    Uint32Array.from(order, (i) => ids[i]!),
    Uint8Array.from(order, (i) => ratings[i]!),
    Uint32Array.from(order, (i) => votes[i]!),
  ];
}

function sleep(ms: number): Promise<void> {
  return new Promise((r) => setTimeout(r, ms).unref?.());
}

/** The real download: Node's fetch, as a stream. */
export const httpDownload: Download = async (url) => {
  const res = await fetch(url, { signal: AbortSignal.timeout(60000) });
  if (!res.ok || !res.body) throw new Error(`imdb ratings ${res.status}`);
  return Readable.fromWeb(res.body as import('node:stream/web').ReadableStream);
};
