/**
 * A token bucket per caller: [capacity] requests at once, refilled at
 * [perMinute] a minute. Kept per instance (with few instances allowed, the
 * real limit is a small multiple of this), which is enough to stop a script
 * from hammering IGDB through the proxy.
 */
export class RateLimiter {
  private readonly buckets = new Map<string, { tokens: number; at: number }>();

  constructor(
    private readonly capacity: number,
    private readonly perMinute: number,
    private readonly now: () => number = Date.now,
    private readonly maxCallers = 10000,
  ) {}

  /** Whether [key] may make one more request now (and counts it). */
  allow(key: string): boolean {
    const now = this.now();
    const bucket = this.buckets.get(key) ?? { tokens: this.capacity, at: now };
    const refill = ((now - bucket.at) / 60000) * this.perMinute;
    bucket.tokens = Math.min(this.capacity, bucket.tokens + refill);
    bucket.at = now;
    const allowed = bucket.tokens >= 1;
    if (allowed) bucket.tokens -= 1;
    this.buckets.delete(key);
    this.buckets.set(key, bucket);
    if (this.buckets.size > this.maxCallers) {
      const oldest = this.buckets.keys().next().value;
      if (oldest !== undefined) this.buckets.delete(oldest);
    }
    return allowed;
  }
}

/** What a handler needs of a limit. */
export type Limiter = Pick<RateLimiter, 'allow'>;

/**
 * Who is asking, by X-Forwarded-For. [ip] is its first address, the phone's
 * own; but whoever calls can write that one themselves, a new one each time.
 * [hop] is the last, written by Google's own entrance and not by them.
 */
export function callerOf(forwarded: string | undefined, fallback: string | undefined): { ip: string; hop: string } {
  const chain = (forwarded ?? '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const none = fallback || 'unknown';
  return { ip: chain[0] ?? none, hop: chain.at(-1) ?? none };
}

/**
 * [own], and over it a [wide] limit for all that comes through [hop]: changing
 * the first address at every call no longer goes around it. Wide, since many
 * phones can share that address (a mobile network's).
 */
export function guarded(own: Limiter, wide: Limiter, hop: string): Limiter {
  return { allow: (key) => own.allow(key) && wide.allow(hop) };
}
