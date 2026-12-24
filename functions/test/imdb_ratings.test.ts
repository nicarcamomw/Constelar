import { Readable } from 'node:stream';
import { gzipSync } from 'node:zlib';

import { describe, expect, it, vi } from 'vitest';

import { type Download, ImdbRatings, parseId, RATINGS_URL } from '../src/imdb_ratings.js';

const file = (rows: string[]) => gzipSync(['tconst\taverageRating\tnumVotes', ...rows].join('\n') + '\n');
const serve = (gz: Buffer): Download => vi.fn(async () => Readable.from([gz]));

describe('IMDb ratings dataset', () => {
  it('reads the daily file and finds titles by id', async () => {
    const download = serve(file(['tt0000001\t5.7\t2100', 'tt0245429\t8.6\t900123', 'tt1160419\t8.0\t950000']));
    const imdb = new ImdbRatings(download);
    expect(await imdb.get('tt0245429')).toEqual({ rating: 8.6, votes: 900123 });
    expect(await imdb.get('tt1160419')).toEqual({ rating: 8, votes: 950000 });
    expect(await imdb.get('tt9999999')).toBeNull();
    expect(await imdb.get('nope')).toBeNull();
    expect(imdb.size).toBe(3);
    expect(download).toHaveBeenCalledTimes(1);
    expect(download).toHaveBeenCalledWith(RATINGS_URL);
  });

  it('copes with an unsorted file and bad lines', async () => {
    const imdb = new ImdbRatings(serve(file(['tt0000300\t7.1\t10', 'garbage', 'tt0000002\t6.0\t5', 'tt0000100\tx\t1'])));
    expect(await imdb.get('tt0000002')).toEqual({ rating: 6, votes: 5 });
    expect(await imdb.get('tt0000300')).toEqual({ rating: 7.1, votes: 10 });
    expect(imdb.size).toBe(2);
  });

  it('reloads once a day, keeping the old copy if the new one fails', async () => {
    let now = 0;
    let calls = 0;
    const download: Download = async () => {
      calls++;
      if (calls === 2) throw new Error('down');
      return Readable.from([file([`tt0000001\t${calls === 1 ? '5.0' : '6.0'}\t1`])]);
    };
    const imdb = new ImdbRatings(download, () => now);
    expect((await imdb.get('tt0000001'))?.rating).toBe(5);
    now = 25 * 3600 * 1000;
    // The failing reload runs in the background; the old copy answers.
    expect((await imdb.get('tt0000001'))?.rating).toBe(5);
    await new Promise((r) => setTimeout(r, 10));
    // Not retried right away...
    expect((await imdb.get('tt0000001'))?.rating).toBe(5);
    expect(calls).toBe(2);
    // ...but ten minutes later.
    now += 11 * 60 * 1000;
    await imdb.get('tt0000001');
    // The reload reads the whole file in the background: waited for, not
    // guessed at (a busy machine took longer than a fixed pause).
    for (let i = 0; i < 200 && (await imdb.get('tt0000001'))?.rating !== 6; i++) {
      await new Promise((r) => setTimeout(r, 10));
    }
    expect(calls).toBe(3);
    expect((await imdb.get('tt0000001'))?.rating).toBe(6);
  });

  it('a failed first load answers null, not an error', async () => {
    const imdb = new ImdbRatings(async () => {
      throw new Error('offline');
    });
    expect(await imdb.get('tt0245429')).toBeNull();
  });

  it('a download cut halfway is a failed load, not the end of the instance', async () => {
    const gz = file(Array.from({ length: 5000 }, (_, i) => `tt${String(i + 1).padStart(7, '0')}\t7.0\t${i}`));
    const cut = async () =>
      Readable.from(
        (async function* () {
          yield gz.subarray(0, 200);
          throw new Error('timeout');
        })(),
      );
    const imdb = new ImdbRatings(cut);
    await expect(imdb.load()).rejects.toThrow('timeout');
    expect(await new ImdbRatings(cut).get('tt0000001')).toBeNull();
  });

  it('ids', () => {
    expect(parseId('tt0245429')).toBe(245429);
    expect(parseId('tt')).toBeNull();
    expect(parseId('nm0000001')).toBeNull();
  });
});
