import type { RateLimiter } from './rate_limit.js';

/** One of a Controller's phones, as the app lists it. */
export interface Device {
  id: string;
  token: string;
  /** When the phone last said it's there (ms). */
  at: number;
}

export interface RachaDeps {
  /** The uid an ID token belongs to; null if it isn't valid. */
  verify(idToken: string): Promise<string | null>;
  devices(uid: string): Promise<Device[]>;
  /** Sends [data] to [tokens]; the ones that no longer exist come back. */
  send(tokens: string[], data: Record<string, string>): Promise<string[]>;
  /** Takes these phones off the list. */
  forget(uid: string, ids: string[]): Promise<void>;
  limiter: RateLimiter;
  now: () => number;
  log: (msg: string, err: unknown) => void;
}

export interface RachaRequest {
  method: string;
  authorization: string | undefined;
  body: unknown;
}

export interface RachaResponse {
  status: number;
  body: Record<string, unknown>;
}

/** A phone silent this long is no longer told: an old one, left in a drawer. */
export const STALE_MS = 60 * 24 * 60 * 60 * 1000;

const DAY = /^\d{4}-\d{2}-\d{2}$/;
const DEVICE = /^[a-z0-9]{8,64}$/;

/**
 * POST /racha {day, device}, with the Controller's ID token: the streak's
 * [day] lit on [device]. Its other phones get a quiet push and take back
 * that night's call. One call a day per phone at most: cheap by design.
 */
export async function handleRacha(req: RachaRequest, deps: RachaDeps): Promise<RachaResponse> {
  if (req.method !== 'POST') return { status: 405, body: { error: 'method' } };
  const bearer = req.authorization?.match(/^Bearer (.+)$/)?.[1];
  if (!bearer) return { status: 401, body: { error: 'auth' } };
  const uid = await deps.verify(bearer).catch(() => null);
  if (!uid) return { status: 401, body: { error: 'auth' } };
  const body = (req.body ?? {}) as Record<string, unknown>;
  const day = body.day, device = body.device;
  if (typeof day !== 'string' || !DAY.test(day) || typeof device !== 'string' || !DEVICE.test(device)) {
    return { status: 400, body: { error: 'body' } };
  }
  if (!deps.limiter.allow(uid)) return { status: 429, body: { error: 'rate' } };
  try {
    const now = deps.now();
    const others = (await deps.devices(uid)).filter(
      (d) => d.id !== device && d.token.length > 0 && now - d.at < STALE_MS,
    );
    if (others.length === 0) return { status: 200, body: { sent: 0 } };
    const gone = new Set(await deps.send(others.map((d) => d.token), { type: 'racha', day }));
    if (gone.size > 0) {
      await deps.forget(
        uid,
        others.filter((d) => gone.has(d.token)).map((d) => d.id),
      );
    }
    return { status: 200, body: { sent: others.length - gone.size } };
  } catch (err) {
    deps.log('racha relay failed', err);
    return { status: 500, body: { error: 'send' } };
  }
}
