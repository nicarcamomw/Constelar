import { describe, expect, it } from 'vitest';

import { functionUrl, projectId, wakeUp, WAKE_PATHS } from '../src/waker.js';

describe('despertador', () => {
  it('finds the project in what Google sets', () => {
    expect(projectId({ GCLOUD_PROJECT: 'constelar-x' })).toBe('constelar-x');
    expect(projectId({ FIREBASE_CONFIG: '{"projectId":"constelar-y"}' })).toBe('constelar-y');
    expect(projectId({ FIREBASE_CONFIG: 'nope' })).toBeNull();
    expect(projectId({})).toBeNull();
  });

  it('asks what the app asks first, and one failure stops nothing', async () => {
    const asked: string[] = [];
    const done = await wakeUp(
      async (url) => {
        asked.push(url);
        if (url.includes('/tmdb/')) throw new Error('asleep');
        return { status: 200, ok: true, json: async () => ({}), text: async () => '' } as never;
      },
      'p',
      ['igdb', 'tmdb'],
    );
    expect(asked).toEqual([
      ...WAKE_PATHS.igdb.map((p) => functionUrl('p', 'igdb') + p),
      ...WAKE_PATHS.tmdb.map((p) => functionUrl('p', 'tmdb') + p),
    ]);
    expect(asked[0]).toBe('https://us-central1-p.cloudfunctions.net/igdb/trending?limit=18');
    expect(done).toEqual([
      'igdb/trending?limit=18 200',
      'igdb/warm 200',
      'tmdb/trending?limit=30&lang=es failed: asleep',
      'tmdb/warm?lang=es failed: asleep',
    ]);
  });
});
