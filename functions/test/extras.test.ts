import { describe, expect, it } from 'vitest';

import { gameQuery, mapExtras, toDetails } from '../src/igdb.js';

describe('extras: DLCs, expansions and other versions', () => {
  it('asks IGDB for each kind, with its cover and launch', () => {
    const q = gameQuery(7);
    for (const f of ['dlcs', 'expansions', 'standalone_expansions', 'remakes', 'remasters']) {
      expect(q).toContain(`${f}.name,${f}.cover.image_id,${f}.first_release_date`);
    }
  });

  it('lists each once, oldest first, with its kind', () => {
    const extras = mapExtras({
      dlcs: [
        { id: 3, name: 'Late DLC', first_release_date: 1_700_000_000 },
        { id: 2, name: 'Also an expansion', first_release_date: 1_600_000_000 },
        { id: 9, name: 'No date' },
        { name: 'No id' },
      ],
      expansions: [{ id: 2, name: 'Shadow of the Erdtree', cover: { image_id: 'co1' }, first_release_date: 1_600_000_000 }],
      remasters: [{ id: 5, name: 'Remastered', first_release_date: 1_650_000_000 }],
    });
    expect(extras).toEqual([
      { id: 2, name: 'Shadow of the Erdtree', year: 2020, coverId: 'co1', kind: 'expansion' },
      { id: 5, name: 'Remastered', year: 2022, coverId: null, kind: 'remaster' },
      { id: 3, name: 'Late DLC', year: 2023, coverId: null, kind: 'dlc' },
      { id: 9, name: 'No date', year: null, coverId: null, kind: 'dlc' },
    ]);
  });

  it('is empty when the game has none', () => {
    expect(toDetails({ id: 1, name: 'X' })!.extras).toEqual([]);
  });
});
