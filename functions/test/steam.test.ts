import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse } from '../src/handler.js';
import { type Fetch, TwitchToken } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { type SteamGame, steamUser } from '../src/steam.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

const ID = '76561197960287930';

function deps(steam: (url: URL) => unknown, igdb: (endpoint: string, body: string) => unknown[] = () => [], key = 'secret-key') {
  const fetch = vi.fn<Fetch>(async (url, init) => {
    if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
    if (url.startsWith('https://api.steampowered.com')) {
      const out = steam(new URL(url));
      return typeof out === 'number' ? res(out, {}) : res(200, { response: out });
    }
    return res(200, igdb(url.split('/v4/')[1], init?.body ?? ''));
  });
  const log = vi.fn();
  const d: IgdbDeps = {
    fetch,
    token: new TwitchToken(fetch, () => 'id', () => 'secret'),
    clientId: () => 'id',
    cache: new TtlCache<IgdbResponse>(100),
    limiter: new RateLimiter(50, 50),
    steamKey: () => key,
    steamLimiter: new RateLimiter(2, 1),
    log,
  };
  return { ...d, fetch, log };
}

const get = (query: Record<string, string> = {}) => ({ method: 'GET', path: '/steam', query, ip: '1.2.3.4' });
const gamesOf = (out: IgdbResponse) => (out.body as { games: SteamGame[] }).games;

describe('steam', () => {
  it('reads who was meant from a link, a number or a name', () => {
    expect(steamUser(` https://steamcommunity.com/profiles/${ID}/ `)).toEqual({ id: ID });
    expect(steamUser(ID)).toEqual({ id: ID });
    expect(steamUser('steamcommunity.com/id/gabe-logan_1/games?tab=all')).toEqual({ name: 'gabe-logan_1' });
    expect(steamUser('gabelogannewell')).toEqual({ name: 'gabelogannewell' });
    for (const bad of ['', 'x', 'a name with spaces', 'https://example.com/id/x', 'a&key=1']) expect(steamUser(bad)).toBeNull();
  });

  it('says whether it can ask Steam, and asks nothing without a key', async () => {
    expect((await handleIgdb(get(), deps(() => ({})))).body).toEqual({ ready: true });
    const off = deps(() => ({}), undefined, '');
    expect((await handleIgdb(get(), off)).body).toEqual({ ready: false });
    expect((await handleIgdb(get({ user: ID }), off)).status).toBe(404);
    expect((await handleIgdb(get(), { ...off, steamKey: undefined })).body).toEqual({ ready: false });
    expect(off.fetch).not.toHaveBeenCalled();
  });

  it("brings a library, each game as IGDB's: editions and ports as their original", async () => {
    const d = deps(
      (url) => {
        if (url.pathname.includes('ResolveVanityURL')) {
          expect(url.searchParams.get('vanityurl')).toBe('gabe');
          return { success: 1, steamid: ID };
        }
        expect(url.searchParams.get('steamid')).toBe(ID);
        return {
          game_count: 5,
          games: [
            { appid: 10, name: 'Never Played', playtime_forever: 0, rtime_last_played: 0 },
            { appid: 20, name: 'Hades', playtime_forever: 600, rtime_last_played: 1700000000 },
            { appid: 30, name: 'The Witcher 3 GOTY', playtime_forever: 90 },
            { appid: 40, name: 'Some Port', playtime_forever: 30 },
            { appid: 50, name: 'A Server Tool', playtime_forever: 5 },
          ],
        };
      },
      (endpoint, body) => {
        if (endpoint === 'external_games') {
          expect(body).toContain('uid = ("20","30","40","50","10")');
          return [
            // Two of IGDB's say they are it: the one of its name.
            { uid: '20', game: 201 }, { uid: '20', game: 200 },
            { uid: '30', game: 301 }, { uid: '40', game: 401 }, { uid: '10', game: 100 },
          ];
        }
        const all = [
          { id: 100, name: 'Never Played' },
          { id: 200, name: 'Hades', summary: 'Long.' }, { id: 201, name: 'Hades: Demo' },
          { id: 300, name: 'The Witcher 3' }, { id: 301, name: 'The Witcher 3: GOTY', version_parent: 300 },
          { id: 400, name: 'The Original' }, { id: 401, name: 'Some Port', game_type: 11, parent_game: 400 },
        ];
        const ids = /id = \(([\d,]+)\)/.exec(body)![1].split(',').map(Number);
        return all.filter((g) => ids.includes(g.id));
      },
    );
    const out = await handleIgdb(get({ user: 'gabe' }), d);
    expect(out).toMatchObject({ status: 200, maxAge: 0 });
    expect(gamesOf(out).map((g) => [g.appId, g.minutes, g.lastPlayed, g.game?.id ?? null])).toEqual([
      [20, 600, 1700000000, 200],
      [30, 90, null, 300],
      [40, 30, null, 400],
      [50, 5, null, null],
      [10, 0, null, 100],
    ]);
    expect(gamesOf(out)[0].game?.summary).toBeNull();
  });

  it('tells a profile that is not there from one that hides its games, and an empty one', async () => {
    expect((await handleIgdb(get({ user: 'nobody' }), deps(() => ({ success: 42 })))).body).toEqual({ games: [], trouble: 'missing' });
    expect((await handleIgdb(get({ user: 'not a name' }), deps(() => 500))).body).toEqual({ games: [], trouble: 'missing' });
    expect((await handleIgdb(get({ user: ID }), deps(() => ({})))).body).toEqual({ games: [], trouble: 'private' });
    expect((await handleIgdb(get({ user: ID }), deps(() => ({ game_count: 0 })))).body).toEqual({ games: [] });
  });

  it('Steam failing is said without its key; asking too much is stopped', async () => {
    const d = deps(() => 403);
    expect((await handleIgdb(get({ user: ID }), d)).status).toBe(502);
    expect(String(d.log.mock.calls[0][1])).toContain('403');
    expect(String(d.log.mock.calls[0][1])).not.toContain('secret-key');
    await handleIgdb(get({ user: ID }), d);
    expect((await handleIgdb(get({ user: ID }), d)).status).toBe(429);
  });
});
