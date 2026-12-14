import type { Fetch } from './igdb.js';

/**
 * The despertador: every 15 minutes it asks igdb and tmdb for the same
 * trending lists the app opens with. An instance stays up for a while after
 * its last request, so the functions are rarely asleep when someone
 * searches, and their memory keeps those lists ready. Unlike minInstances
 * (billed every second, even idle) this fits in the free tier.
 */

/** What each function is asked: exactly what the app asks first, and to
 * build its dictionary of known titles (forgiving searches) if it hasn't. */
export const WAKE_PATHS: Record<'igdb' | 'tmdb', string[]> = {
  igdb: ['/trending?limit=18', '/warm'],
  tmdb: ['/trending?limit=30&lang=es', '/warm?lang=es'],
};

/** The project these functions run in, from what Google sets. */
export function projectId(env: Record<string, string | undefined>): string | null {
  if (env.GCLOUD_PROJECT) return env.GCLOUD_PROJECT;
  try {
    const id = JSON.parse(env.FIREBASE_CONFIG ?? '{}').projectId;
    return typeof id === 'string' && id ? id : null;
  } catch {
    return null;
  }
}

export function functionUrl(project: string, name: string, region = 'us-central1'): string {
  return `https://${region}-${project}.cloudfunctions.net/${name}`;
}

/**
 * Asks every path at once; one failing doesn't stop the rest. Answers
 * "igdb/trending?limit=18 200" lines, for the log.
 */
export async function wakeUp(fetch: Fetch, project: string, names: Array<'igdb' | 'tmdb'>): Promise<string[]> {
  const asks = names.flatMap((name) =>
    WAKE_PATHS[name].map(async (path) => {
      const what = `${name}${path}`;
      try {
        const res = await fetch(functionUrl(project, name) + path);
        return `${what} ${res.status}`;
      } catch (err) {
        return `${what} failed: ${err instanceof Error ? err.message : String(err)}`;
      }
    }),
  );
  return Promise.all(asks);
}
