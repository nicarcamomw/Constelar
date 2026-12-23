import { WAKE_PATHS } from './waker.js';

/**
 * Firebase App Check: whether a request comes from Constelar, on a phone
 * Google vouches for, and not from anyone who found the function's address.
 *
 * - off: nobody is asked.
 * - watch: everyone goes through, and the log says who would not.
 * - enforce: only the app (docs/FIREBASE.md, "App Check").
 */
export type AppCheckMode = 'off' | 'watch' | 'enforce';

export function appCheckMode(value: string | undefined): AppCheckMode {
  const v = (value ?? '').trim().toLowerCase();
  return v === 'enforce' || v === 'off' ? v : 'watch';
}

export interface Visit {
  method: string;
  path: string;
  query: Record<string, string>;
  /** The X-Firebase-AppCheck header. */
  token: string | undefined;
}

export interface AppCheckDeps {
  mode: AppCheckMode;
  /** Throws when the token isn't good. */
  verify: (token: string) => Promise<unknown>;
  log: (verdict: 'ok' | 'missing' | 'bad' | 'unknown', path: string) => void;
}

/** Whether a request to [name] goes through. */
export async function admits(name: 'igdb' | 'tmdb', visit: Visit, deps: AppCheckDeps): Promise<boolean> {
  if (deps.mode === 'off' || visit.method === 'OPTIONS' || isDespertador(name, visit)) return true;
  const verdict = await judge(visit.token, deps.verify);
  // Never the query: it's what someone searched.
  deps.log(verdict, visit.path);
  // Google's keys out of reach: no reason to leave everyone out.
  return deps.mode === 'watch' || verdict === 'ok' || verdict === 'unknown';
}

async function judge(token: string | undefined, verify: AppCheckDeps['verify']) {
  if (!token) return 'missing' as const;
  try {
    await verify(token);
    return 'ok' as const;
  } catch (err) {
    const cause = (err as { cause?: { code?: unknown } } | null)?.cause;
    return cause?.code === 'key-fetch-error' ? ('unknown' as const) : ('bad' as const);
  }
}

/**
 * The despertador has no phone to vouch for it. What it asks, to the letter,
 * is let through whoever asks: it's always the same two answers, from memory.
 */
function isDespertador(name: 'igdb' | 'tmdb', visit: Visit): boolean {
  const asked = Object.entries(visit.query);
  return WAKE_PATHS[name].some((wake) => {
    const url = new URL(wake, 'https://constelar');
    const params = [...url.searchParams];
    return (
      visit.path === url.pathname && asked.length === params.length && params.every(([k, v]) => visit.query[k] === v)
    );
  });
}
