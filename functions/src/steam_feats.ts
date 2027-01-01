import type { Feat, Guide } from './guide.js';
import type { Fetch } from './igdb.js';

/** Steam's names of each language the app speaks, the best one first: what
 * a game doesn't have in it comes in English. */
const SPOKEN: Record<string, string[]> = { es: ['latam', 'spanish'], ja: ['japanese'] };

/** An achievement's id, the same as in our guides: what's kept as got goes
 * from one platform's list to the other's. */
export function featId(name: string): string {
  const plain = name
    .normalize('NFKD')
    .replace(/[^\x00-\x7f]/g, '')
    .toLowerCase()
    .replace(/'/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  return plain.slice(0, 60) || 'x';
}

interface Raw {
  internal_name?: unknown;
  localized_name?: unknown;
  localized_desc?: unknown;
  hidden?: unknown;
  player_percent_unlocked?: unknown;
}

const text = (v: unknown) => (typeof v === 'string' ? v.replace(/\s+/g, ' ').trim() : '');

async function ask(fetch: Fetch, app: number, language: string): Promise<Raw[]> {
  const res = await fetch(
    `https://api.steampowered.com/IPlayerService/GetGameAchievements/v1/?appid=${app}&language=${language}`,
  );
  if (!res.ok) throw new Error(`steam achievements ${res.status}`);
  const list = ((await res.json()) as { response?: { achievements?: unknown } }).response?.achievements;
  return Array.isArray(list) ? (list as Raw[]).slice(0, 600) : [];
}

/**
 * Steam's own list for the game [app], its words in [lang] as Steam has
 * them: no key is needed for it. What [guide] knows of the same ones (of the
 * story, can be missed, where it's got) goes along. `english` if Steam
 * doesn't speak [lang] for this game.
 */
export async function steamFeats(
  fetch: Fetch,
  app: number,
  lang: string,
  guide: Guide | null,
): Promise<{ feats: Feat[]; english: boolean }> {
  const spoken = SPOKEN[lang] ?? [];
  const [en, ...others] = await Promise.all([ask(fetch, app, 'english'), ...spoken.map((l) => ask(fetch, app, l))]);
  const told = others.map((list) => new Map(list.map((m) => [m.internal_name, m])));
  const known = new Map((guide?.feats ?? []).map((f) => [f.id, f]));
  const used = new Map<string, number>();
  let other = spoken.length === 0;
  const feats = en.flatMap((raw): Feat[] => {
    const name = text(raw.localized_name);
    if (!name) return [];
    const base = featId(name);
    const n = (used.get(base) ?? 0) + 1;
    used.set(base, n);
    const ours = known.get(base);
    const d = text(raw.localized_desc);
    const said = told.map((list) => list.get(raw.internal_name));
    const first = (of: (r?: Raw) => string, en: string) => said.map(of).find((w) => w && w !== en) ?? en;
    const words = first((r) => text(r?.localized_desc), d);
    if (words !== d) other = true;
    const rarity = Number(raw.player_percent_unlocked);
    return [
      {
        id: n > 1 ? `${base}-${n}` : base,
        n: first((r) => text(r?.localized_name), name),
        d: words,
        ...(raw.hidden || ours?.s ? { s: 1 as const } : {}),
        ...(ours?.m ? { m: 1 as const } : {}),
        ...(ours?.at ? { at: ours.at } : {}),
        ...(ours?.x ? { x: ours.x } : {}),
        ...(Number.isFinite(rarity) && raw.player_percent_unlocked !== undefined ? { r: rarity } : {}),
      },
    ];
  });
  return { feats, english: !other };
}

/** [feats] in Steam's words where it has the same one: the game's own ones,
 * better than a translation. */
export function inSteamWords(feats: Feat[], steam: Feat[]): Feat[] {
  const by = new Map(steam.map((f) => [f.id, f]));
  return feats.map((f) => {
    const same = by.get(f.id);
    return same ? { ...f, n: same.n, d: same.d || f.d } : f;
  });
}
