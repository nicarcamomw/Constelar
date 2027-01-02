import { mkdtemp, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import { type Guide, guidesIn, tellIn } from '../src/guide.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse } from '../src/handler.js';
import { type Fetch, TwitchToken } from '../src/igdb.js';
import { featId } from '../src/steam_feats.js';
import { RateLimiter } from '../src/rate_limit.js';
import { type TranslationStore, Translator } from '../src/translate.js';

const res = (status: number, body: unknown) => ({
  ok: status < 400,
  status,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

const re2: Guide = {
  ways: [
    { id: 'leon', name: 'Leon', stops: ['Gas Station', 'Police Station', ''] },
    { id: 'claire', name: 'Claire', stops: ['Gas Station', 'Orphanage', ''] },
  ],
  feats: [
    { id: 'hats-off', n: 'Hats Off', d: "Shoot off Tyrant's hat.", t: 'b' },
    { id: 'never-ending-rain', n: 'Never-Ending Rain', d: 'Escape the police station.', t: 'b', s: 1, at: 2 },
  ],
};

/** Translates to capitals; [status] for one that fails. */
const google = (status = 200) =>
  vi.fn<Fetch>(async (_, init) => {
    if (status !== 200) return res(status, {});
    const q = [JSON.parse(init!.body!).q].flat() as string[];
    return res(200, { data: { translations: q.map((t) => ({ translatedText: t.toUpperCase() })) } });
  });
const translator = (f: Fetch, store?: TranslationStore) =>
  new Translator(f, async () => ({ value: 'tok', seconds: 3600 }), store);

function deps(more: Partial<IgdbDeps> = {}, raw: Record<string, unknown> = {}) {
  const fetch = vi.fn<Fetch>(async (url) =>
    url.startsWith('https://id.twitch.tv') ? res(200, { access_token: 'tok', expires_in: 3600 }) : res(200, [raw]),
  );
  return {
    fetch,
    token: new TwitchToken(fetch, () => 'id', () => 'secret'),
    clientId: () => 'id',
    cache: new TtlCache<IgdbResponse>(100),
    limiter: new RateLimiter(10, 1),
    guides: async (id: number) => (id === 19686 ? re2 : null),
    ...more,
  };
}
const get = (query: Record<string, string>) => ({ method: 'GET', path: '/guide', query, ip: '1.2.3.4' });
const guideOf = (r: IgdbResponse) => (r.body as { guide: Guide | null }).guide;

describe('/guide', () => {
  it('a game with one: its ways and what each achievement asks, in the language', async () => {
    const out = await handleIgdb(get({ id: '19686', lang: 'es' }), deps({ translator: translator(google()) }));
    const g = guideOf(out)!;
    expect(out.maxAge).toBe(86400);
    expect(g.lang).toBe('es');
    // The official names stay; the translated ones go beside them.
    expect(g.ways![1]).toEqual({
      id: 'claire',
      name: 'Claire',
      stops: ['Gas Station', 'Orphanage', ''],
      tr: ['GAS STATION', 'ORPHANAGE', ''],
    });
    expect(g.feats![1]).toEqual({ ...re2.feats![1], d: 'ESCAPE THE POLICE STATION.' });
  });

  it("what there's to find, its names in the language beside the official ones", async () => {
    const more: Guide = {
      items: [{ id: 'hot-springs', n: 'Hot Springs', c: 18 }],
      bosses: [{ id: 'khotun', n: 'Khotun' }],
      again: 1,
    };
    const d = (f = google()) => deps({ guides: async () => more, translator: translator(f), log: () => {} });
    expect(guideOf(await handleIgdb(get({ id: '7', lang: 'es' }), d()))).toEqual({
      items: [{ id: 'hot-springs', n: 'Hot Springs', c: 18, tr: 'HOT SPRINGS' }],
      bosses: [{ id: 'khotun', n: 'Khotun', tr: 'KHOTUN' }],
      again: 1,
      lang: 'en',
    });
    const out = await handleIgdb(get({ id: '7', lang: 'es' }), d(google(403)));
    expect(guideOf(out)).toEqual({ ...more, lang: 'en' });
    expect(out.maxAge).toBe(600);
  });

  it('the names put by hand win over the machine, and it is not asked for them', async () => {
    const more: Guide = {
      bosses: [
        { id: 'n-gin', n: 'N. Gin', es: 'N. Gin' },
        { id: 'bed-of-chaos', n: 'Bed of Chaos', es: 'Lecho del Caos' },
        { id: 'isshin-ashina', n: 'Isshin Ashina' },
        { id: 'stray-demon', n: 'Stray Demon' },
      ],
    };
    const asked: string[] = [];
    const translate = async (texts: string[]) => {
      asked.push(...texts);
      return texts.map((t) => (t === 'Stray Demon' ? 'demonio errante' : t.toLowerCase()));
    };
    const names = async (lang: string) => (await tellIn(more, lang, translate)).guide.bosses!;
    expect(await names('es')).toEqual([
      { id: 'n-gin', n: 'N. Gin', tr: 'N. Gin' },
      { id: 'bed-of-chaos', n: 'Bed of Chaos', tr: 'Lecho del Caos' },
      { id: 'isshin-ashina', n: 'Isshin Ashina', tr: 'Isshin Ashina' },
      { id: 'stray-demon', n: 'Stray Demon', tr: 'Demonio errante' },
    ]);
    expect(asked).toEqual(['Isshin Ashina', 'Stray Demon']);
    // A Spanish name is only for Spanish; one of its own, for everybody.
    asked.length = 0;
    expect((await names('fr'))[0].tr).toBe('N. Gin');
    expect(asked).toContain('Bed of Chaos');
  });

  it('in English as it is; and if the translation fails, English for a while', async () => {
    const f = google(403);
    const d = deps({ translator: translator(f), log: () => {} });
    expect(guideOf(await handleIgdb(get({ id: '19686', lang: 'en' }), d))).toEqual(re2);
    expect(f).not.toHaveBeenCalled();
    const out = await handleIgdb(get({ id: '19686', lang: 'ja' }), d);
    expect(guideOf(out)).toEqual({ ...re2, lang: 'en' });
    expect(out.maxAge).toBe(600);
  });

  it("a remaster has its original's; a remake, and a game with none, nothing", async () => {
    const ask = async (raw: Record<string, unknown>) => guideOf(await handleIgdb(get({ id: '5' }), deps({}, raw)));
    expect(await ask({ id: 5, game_type: 9, parent_game: 19686 })).toEqual(re2);
    expect(await ask({ id: 5, game_type: 0, version_parent: 19686 })).toEqual(re2);
    expect(await ask({ id: 5, game_type: 8, parent_game: 19686 })).toBeNull();
    expect(await ask({ id: 5, game_type: 0 })).toBeNull();
  });

  it('a server without guides says there is none, and asks nobody', async () => {
    const d = deps({ guides: undefined });
    expect(guideOf(await handleIgdb(get({ id: '19686' }), d))).toBeNull();
    expect(d.fetch).not.toHaveBeenCalled();
    expect((await handleIgdb(get({ id: '../1' }), d)).status).toBe(400);
  });

  it('read from their folder', async () => {
    const dir = await mkdtemp(join(tmpdir(), 'guias-'));
    await writeFile(join(dir, '7.json'), JSON.stringify(re2));
    await writeFile(join(dir, '8.json'), 'rot');
    const guides = guidesIn(dir);
    expect(await guides(7)).toEqual(re2);
    expect(await guides(9)).toBeNull();
    await expect(guides(8)).rejects.toThrow();
  });
});

describe("Steam's own list", () => {
  const list = (names: [string, string, string, boolean][]) => ({
    response: {
      achievements: names.map(([id, n, d, hidden], i) => ({
        internal_name: id,
        localized_name: n,
        localized_desc: d,
        hidden,
        player_percent_unlocked: `${i + 4.5}`,
      })),
    },
  });
  const english = list([
    ['A1', 'Hats Off', "Shoot off Tyrant's hat.", false],
    ['A2', 'Never-Ending Rain', '', true],
    ['A3', 'Only on PC', 'Press F1.', false],
  ]);
  const spanish = list([
    ['A3', 'Solo en PC', 'Aprieta F1.', false],
    ['A1', 'Fuera gorros', 'Quítale el gorro.', false],
    ['A2', 'Lluvia sin fin', '', true],
  ]);
  const latin = list([['A1', 'Sin gorro', 'Bótale el gorro.', false]]);
  const world = (steam: (lang: string) => unknown, status = 200) =>
    vi.fn<Fetch>(async (url) => {
      if (url.startsWith('https://id.twitch.tv')) return res(200, { access_token: 'tok', expires_in: 3600 });
      if (url.includes('external_games')) return res(200, [{ uid: '883710' }, { uid: 'sub/1' }]);
      if (url.includes('api.steampowered.com')) return res(status, steam(new URL(url).searchParams.get('language')!));
      return res(200, []);
    });
  const withWorld = (fetch: Fetch, more: Partial<IgdbDeps> = {}) =>
    deps({ fetch, token: new TwitchToken(fetch, () => 'id', () => 'secret'), translator: translator(google()), ...more });

  it('goes beside ours in its own words, with what ours knows of the same ones', async () => {
    // Latin America's words first; Spain's where there are none.
    const fetch = world((l) => (l === 'latam' ? latin : l === 'spanish' ? spanish : english));
    const g = guideOf(await handleIgdb(get({ id: '19686', lang: 'es' }), withWorld(fetch)))!;
    // The same one of PlayStation says it with those words; the rest is translated.
    expect(g.feats!.map((f) => [f.n, f.d, f.t])).toEqual([
      ['Sin gorro', 'Bótale el gorro.', 'b'],
      ['Lluvia sin fin', 'ESCAPE THE POLICE STATION.', 'b'],
    ]);
    expect(g.steam).toEqual([
      { id: 'hats-off', n: 'Sin gorro', d: 'Bótale el gorro.', r: 4.5 },
      // Hidden, and without words: ours has them, and where it's got.
      { id: 'never-ending-rain', n: 'Lluvia sin fin', d: 'ESCAPE THE POLICE STATION.', s: 1, at: 2, r: 5.5 },
      { id: 'only-on-pc', n: 'Solo en PC', d: 'Aprieta F1.', r: 6.5 },
    ]);
  });

  it("a game we have no guide of still has Steam's, translated if Steam only speaks English", async () => {
    const g = guideOf(await handleIgdb(get({ id: '5', lang: 'es' }), withWorld(world(() => english))))!;
    expect(g.feats).toBeUndefined();
    expect(g.steam!.map((f) => f.d)).toEqual(["SHOOT OFF TYRANT'S HAT.", '', 'PRESS F1.']);
  });

  it('with Steam down, ours alone, and asked again before long', async () => {
    const d = withWorld(world(() => ({}), 503), { log: () => {} });
    const out = await handleIgdb(get({ id: '19686', lang: 'es' }), d);
    expect(guideOf(out)!.feats).toHaveLength(2);
    expect(guideOf(out)!.steam).toBeUndefined();
    expect(out.maxAge).toBe(600);
  });

  it('names make the same ids as in our guides', () => {
    expect(featId("Don't Say: “Ñandú” ½!")).toBe('dont-say-nandu-12');
    expect(featId('真実')).toBe('x');
  });
});

describe('names put by hand', () => {
  const mine: Guide = {
    ways: [{ id: 'a', stops: ['Chop', 'Keyes', ''], es: ['Chuleta', 'Keyes', ''] }],
    bosses: [{ id: 'x', n: 'N. Gin', es: 'N. Gin' }],
  };
  const told = (f: Fetch, lang: string) =>
    handleIgdb(get({ id: '7', lang }), deps({ guides: async () => mine, translator: translator(f) })).then((o) => guideOf(o)!);

  it("in Spanish the stops' are said without asking the machine", async () => {
    const f = google();
    expect((await told(f, 'es')).ways).toEqual([{ id: 'a', stops: ['Chop', 'Keyes', ''], tr: ['Chuleta', 'Keyes', ''] }]);
    expect(f).not.toHaveBeenCalled();
  });

  it('in Japanese only what has a translation is asked', async () => {
    const f = google();
    expect((await told(f, 'ja')).ways![0].tr).toEqual(['CHOP', 'Keyes', '']);
    expect(JSON.parse(f.mock.calls[0][1]!.body!).q).toBe('Chop');
  });

  it("in English they don't travel", async () => {
    expect(await told(google(), 'en')).toEqual({ ways: [{ id: 'a', stops: ['Chop', 'Keyes', ''] }], bosses: [{ id: 'x', n: 'N. Gin' }] });
  });

  it('the full stop the machine adds is taken away', async () => {
    const f = vi.fn<Fetch>(async () => res(200, { data: { translations: [{ translatedText: 'llega a la torre.' }, { translatedText: 'Fin.' }] } }));
    const { guide } = await tellIn({ ways: [{ id: 'a', stops: ['Reach the tower', 'End.'] }] }, 'es', (t, l) => translator(f).translateList(t, l));
    expect(guide.ways![0].tr).toEqual(['Llega a la torre', 'Fin.']);
  });
});

describe("the month's letters", () => {
  const counted = (used: number) => {
    const kept = new Map<string, string>();
    const letters = new Map<string, number>([['2027-01', used]]);
    const store: TranslationStore = {
      get: async (k) => kept.get(k) ?? null,
      set: async (k, v) => void kept.set(k, v),
      spend: async (month, n, most) => {
        const was = letters.get(month) ?? 0;
        if (n > 0 && was + n > most) return false;
        letters.set(month, was + n);
        return true;
      },
    };
    return { store, letters };
  };
  // Still January for Google.
  const now = () => Date.parse('2027-02-01T05:00:00Z');
  const at = (f: Fetch, store: TranslationStore) => new Translator(f, async () => ({ value: 'tok', seconds: 3600 }), store, now);

  it('what is asked counts once, and what is kept no more', async () => {
    const { store, letters } = counted(0);
    await at(google(), store).translateList(['abc', 'de'], 'es');
    await at(google(), store).translateList(['abc', 'de'], 'es');
    await at(google(), store).translate('fghi', 'es');
    expect(letters.get('2027-01')).toBe(9);
  });

  it('with none left Google is not asked, and what was kept is still said', async () => {
    const { store } = counted(449_995);
    const f = google();
    expect(await at(f, store).translate('abc', 'es')).toBe('ABC');
    expect(await at(f, store).translate('defg', 'es')).toBeNull();
    expect(await at(f, store).translateList(['defg'], 'es')).toBeNull();
    expect(await at(f, store).translate('abc', 'es')).toBe('ABC');
    expect(f).toHaveBeenCalledTimes(1);
  });

  it('what fails is given back', async () => {
    const { store, letters } = counted(10);
    await expect(at(google(403), store).translate('abc', 'es')).rejects.toThrow();
    expect(letters.get('2027-01')).toBe(10);
  });

  it('if it cannot be counted, it is not asked', async () => {
    const f = google();
    const store = { ...counted(0).store, spend: () => Promise.reject(new Error('down')) };
    expect(await at(f, store).translate('abc', 'es')).toBeNull();
    expect(f).not.toHaveBeenCalled();
  });
});

describe('a list of short texts', () => {
  it('asked in batches, kept whole for the next instance', async () => {
    const kept = new Map<string, string>();
    const store: TranslationStore = { get: async (k) => kept.get(k) ?? null, set: async (k, v) => void kept.set(k, v) };
    const texts = Array.from({ length: 230 }, (_, i) => `one ${i}`);
    const f = google();
    const caps = texts.map((t) => t.toUpperCase());
    expect(await translator(f, store).translateList(texts, 'es')).toEqual(caps);
    expect(f).toHaveBeenCalledTimes(3);
    const other = google();
    expect(await translator(other, store).translateList(texts, 'es')).toEqual(caps);
    expect(other).not.toHaveBeenCalled();
  });
});
