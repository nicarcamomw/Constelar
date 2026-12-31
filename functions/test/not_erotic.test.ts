import { describe, expect, it } from 'vitest';

import { browseQuery, countQuery, parseBrowse } from '../src/browse.js';
import {
  containsQuery,
  gameQuery,
  idsPageQuery,
  idsQuery,
  knownGamesQuery,
  NOT_EROTIC,
  originalsQuery,
  sagaQuery,
  searchQuery,
  studioGamesQuery,
  trendingQuery,
} from '../src/igdb.js';

describe('erotic games', () => {
  const none = new Map<string, number>();
  const browse = (q: Record<string, string>) => parseBrowse(q)!;

  it('are left out of everything the app offers', () => {
    const asked = {
      search: searchQuery('summer', 20),
      contains: containsQuery('summer'),
      originals: originalsQuery('summer'),
      known: knownGamesQuery(0),
      ids: idsQuery([1, 2], 20),
      trending: trendingQuery(1_800_000_000, 20),
      saga: sagaQuery({ field: 'collections', id: 3 }, 1_800_000_000),
      studio: studioGamesQuery([4]),
      browse: browseQuery(browse({ sort: 'newest' }), none, 1_800_000_000),
      browseWords: browseQuery(browse({ q: 'summer' }), none, 1_800_000_000),
      count: countQuery(browse({ sort: 'newest' }), none, 1_800_000_000),
      occasion: browseQuery(browse({ occasion: 'valentine' }), none, 1_800_000_000),
    };
    for (const [name, q] of Object.entries(asked)) {
      // Once, among the conditions.
      expect(q.split(NOT_EROTIC).length, name).toBe(2);
      expect(q.indexOf('where '), name).toBeLessThan(q.indexOf(NOT_EROTIC));
    }
  });

  it('keep the games with no themes at all', () => {
    expect(NOT_EROTIC).toContain('themes = null |');
  });

  it("are still answered by their own id: they're someone's already", () => {
    expect(gameQuery(5)).not.toContain(NOT_EROTIC);
    expect(idsPageQuery([5])).not.toContain(NOT_EROTIC);
  });
});
