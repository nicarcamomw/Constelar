import { describe, expect, it, vi } from 'vitest';

import { TtlCache } from '../src/cache.js';
import { handleIgdb, type IgdbDeps, type IgdbResponse } from '../src/handler.js';
import { type Fetch, gameQuery, mapCompanies, mapScreenshots, mapVideos, toDetails, TwitchToken } from '../src/igdb.js';
import { RateLimiter } from '../src/rate_limit.js';
import { toImages, toVideos } from '../src/tmdb.js';
import { type TranslationStore, Translator } from '../src/translate.js';

const res = (status: number, body: unknown) => ({
  status,
  ok: status >= 200 && status < 300,
  json: async () => body,
  text: async () => JSON.stringify(body),
});

const hollow = {
  id: 14593,
  name: 'Hollow Knight',
  summary: 'A 2D action adventure.',
  storyline: 'Beneath the fading town of Dirtmouth sleeps a kingdom.',
  involved_companies: [
    { company: { name: 'Team Cherry' }, developer: true, publisher: true },
    { company: { name: 'Fangamer' }, developer: false, publisher: true },
    { company: {}, developer: true },
  ],
  game_type: 0,
  screenshots: [{ image_id: 'sc1' }, { image_id: 'sc2' }],
  artworks: [{ image_id: 'ar1' }, { image_id: 'sc1' }],
  videos: [
    { video_id: 'gameplay123', name: 'Gameplay video' },
    { video_id: 'UAO2urG23S4', name: 'Launch Trailer' },
    { video_id: 'not a youtube id', name: 'Bad' },
    { video_id: 'UAO2urG23S4', name: 'Again' },
  ],
};

describe('IGDB media', () => {
  it('asks for screenshots, artworks and videos only in /game', () => {
    expect(gameQuery(1)).toContain('screenshots.image_id');
    expect(gameQuery(1)).toContain('videos.video_id');
  });

  it('screenshots first, then artworks, each once', () => {
    expect(mapScreenshots(hollow)).toEqual(['sc1', 'sc2', 'ar1']);
  });

  it('YouTube ids only, trailers first, each once', () => {
    expect(mapVideos(hollow.videos)).toEqual([
      { youtubeId: 'UAO2urG23S4', name: 'Launch Trailer' },
      { youtubeId: 'gameplay123', name: 'Gameplay video' },
    ]);
  });

  it('details carry them, with the summary in English', () => {
    const d = toDetails(hollow)!;
    expect(d.screenshots).toHaveLength(3);
    expect(d.videos).toHaveLength(2);
    expect(d.summaryLang).toBe('en');
  });
});

describe('IGDB companies and story', () => {
  it('asks for them in /game', () => {
    expect(gameQuery(1)).toContain('storyline');
    expect(gameQuery(1)).toContain('involved_companies.company.name');
  });

  it('who made it and who brought it out', () => {
    expect(mapCompanies(hollow.involved_companies)).toEqual({ developers: ['Team Cherry'], publishers: ['Team Cherry', 'Fangamer'] });
    expect(mapCompanies(undefined)).toEqual({ developers: [], publishers: [] });
    const d = toDetails(hollow)!;
    expect(d.storyline).toContain('Dirtmouth');
    expect(d.storylineLang).toBe('en');
    expect(d.developers).toEqual(['Team Cherry']);
  });
});

describe('TMDB media', () => {
  it('trailers and teasers on YouTube, official and in the language first', () => {
    const v = toVideos(
      {
        results: [
          { site: 'YouTube', type: 'Teaser', key: 'teaserAAAAA', official: true, iso_639_1: 'es', name: 'Teaser' },
          { site: 'YouTube', type: 'Trailer', key: 'trailerEnAA', official: true, iso_639_1: 'en', name: 'Trailer' },
          { site: 'YouTube', type: 'Trailer', key: 'trailerEsAA', official: true, iso_639_1: 'es', name: 'Tráiler' },
          { site: 'Vimeo', type: 'Trailer', key: 'vimeoAAAAAA' },
          { site: 'YouTube', type: 'Featurette', key: 'featureAAAA' },
        ],
      },
      'es',
    );
    expect(v.map((x) => x.youtubeId)).toEqual(['trailerEsAA', 'teaserAAAAA', 'trailerEnAA']);
  });

  it('backdrops, the best voted first', () => {
    expect(
      toImages({ backdrops: [{ file_path: '/a.jpg', vote_average: 5 }, { file_path: '/b.jpg', vote_average: 6 }, {}] }),
    ).toEqual(['/b.jpg', '/a.jpg']);
    expect(toImages(undefined)).toEqual([]);
  });
});

describe('summaries in the app language', () => {
  const translateFetch = (status = 200) =>
    vi.fn<Fetch>(async (url, init) => {
      if (url.includes('translation.googleapis.com')) {
        if (status !== 200) return res(status, { error: 'off' });
        const q = JSON.parse(init?.body ?? '{}').q as string;
        const out = q?.includes('Dirtmouth') ? 'Bajo el pueblo de Dirtmouth duerme un reino.' : 'Una aventura de acción en 2D.';
        return res(200, { data: { translations: [{ translatedText: out }] } });
      }
      return res(404, {});
    });

  it('translates once, then from memory, then from the store on another instance', async () => {
    const store = new Map<string, string>();
    const kept: TranslationStore = { get: async (k) => store.get(k) ?? null, set: async (k, v) => void store.set(k, v) };
    const f = translateFetch();
    const t = new Translator(f, async () => 'tok', kept);
    expect(await t.translate('A 2D action adventure.', 'es')).toBe('Una aventura de acción en 2D.');
    expect(await t.translate('A 2D action adventure.', 'es')).toBe('Una aventura de acción en 2D.');
    expect(f).toHaveBeenCalledTimes(1);
    const body = JSON.parse(f.mock.calls[0][1]!.body!);
    expect(body).toMatchObject({ source: 'en', target: 'es', format: 'text' });
    expect(f.mock.calls[0][1]!.headers).toMatchObject({ Authorization: 'Bearer tok' });

    const other = new Translator(translateFetch(), async () => 'tok', kept);
    expect(await other.translate('A 2D action adventure.', 'es')).toBe('Una aventura de acción en 2D.');
  });

  it('English and unknown languages are left alone', async () => {
    const f = translateFetch();
    const t = new Translator(f, async () => 'tok');
    expect(await t.translate('Hi', 'en')).toBeNull();
    expect(await t.translate('Hi', 'fr')).toBeNull();
    expect(f).not.toHaveBeenCalled();
  });

  function deps(translator?: Translator): IgdbDeps & { fetch: ReturnType<typeof vi.fn<Fetch>> } {
    const fetch = vi.fn<Fetch>(async (url) =>
      url.startsWith('https://id.twitch.tv') ? res(200, { access_token: 'tok', expires_in: 3600 }) : res(200, [hollow]),
    );
    return {
      fetch,
      token: new TwitchToken(fetch, () => 'id', () => 'secret'),
      clientId: () => 'id',
      cache: new TtlCache<IgdbResponse>(100),
      limiter: new RateLimiter(10, 1),
      translator,
    };
  }
  const get = (query: Record<string, string>) => ({ method: 'GET', path: '/game', query, ip: '1.2.3.4' });
  type Body = { game: { summary: string; summaryLang: string; screenshots: string[]; storyline: string; storylineLang: string; publishers: string[] } };

  it('/game?lang=es answers in Spanish; English stays English', async () => {
    const d = deps(new Translator(translateFetch(), async () => 'tok'));
    const es = await handleIgdb(get({ id: '14593', lang: 'es' }), d);
    expect((es.body as Body).game.summary).toBe('Una aventura de acción en 2D.');
    expect((es.body as Body).game.summaryLang).toBe('es');
    expect(es.maxAge).toBe(86400);
    expect((es.body as Body).game.storyline).toBe('Bajo el pueblo de Dirtmouth duerme un reino.');
    expect((es.body as Body).game.storylineLang).toBe('es');
    expect((es.body as Body).game.publishers).toEqual(['Team Cherry', 'Fangamer']);
    const en = await handleIgdb(get({ id: '14593', lang: 'en' }), d);
    expect((en.body as Body).game.summary).toBe('A 2D action adventure.');
    expect((en.body as Body).game.screenshots).toEqual(['sc1', 'sc2', 'ar1']);
  });

  it('with the API off, the summary stays in English, kept only a short while', async () => {
    const log = vi.fn();
    const d = { ...deps(new Translator(translateFetch(403), async () => 'tok')), log };
    const out = await handleIgdb(get({ id: '14593', lang: 'ja' }), d);
    expect(out.status).toBe(200);
    expect((out.body as Body).game.summary).toBe('A 2D action adventure.');
    expect((out.body as Body).game.summaryLang).toBe('en');
    expect((out.body as Body).game.storylineLang).toBe('en');
    expect(out.maxAge).toBe(600);
    expect(log).toHaveBeenCalled();
  });
});
