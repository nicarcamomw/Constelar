/**
 * The studios behind the animated films everyone grew up with, for Sunny's
 * rows of them: TMDB's "animation" alone is mostly anime and shorts.
 *
 * As with the occasions, they're asked for by name and never written here as
 * numbers: a name that doesn't exist there is simply left out.
 */

export type Studios = 'animation';

export const STUDIOS: Record<Studios, string[]> = {
  animation: [
    'Walt Disney Pictures',
    'Walt Disney Productions',
    'Walt Disney Animation Studios',
    'Walt Disney Feature Animation',
    'Pixar',
    'DreamWorks Animation',
    'Illumination',
    'Sony Pictures Animation',
    'Blue Sky Studios',
    'Warner Animation Group',
    'Warner Bros. Pictures Animation',
    'Aardman',
    'LAIKA',
  ],
};

/** The request's studios: null for none, undefined for ones unknown. */
export function parseStudios(raw: string | undefined): Studios | null | undefined {
  const s = raw?.trim() || null;
  if (s === null) return null;
  return Object.hasOwn(STUDIOS, s) ? (s as Studios) : undefined;
}

/** The ids of the companies called exactly [name] in a TMDB company search (there can be a few). */
export function companiesNamed(raw: unknown, name: string): number[] {
  const rows = (raw as { results?: unknown })?.results;
  if (!Array.isArray(rows)) return [];
  const wanted = name.toLowerCase();
  return (rows as Record<string, unknown>[])
    .filter((r) => typeof r?.name === 'string' && r.name.trim().toLowerCase() === wanted)
    .map((r) => r.id)
    .filter((n): n is number => typeof n === 'number');
}

/** The ids of the companies that made a title. */
export function companyIdsOf(raw: unknown): number[] {
  const rows = (raw as { production_companies?: unknown })?.production_companies;
  if (!Array.isArray(rows)) return [];
  return (rows as Record<string, unknown>[]).map((c) => c?.id).filter((n): n is number => typeof n === 'number');
}
