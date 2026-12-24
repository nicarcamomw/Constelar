import { describe, expect, it } from 'vitest';

import { callerOf, guarded, RateLimiter } from '../src/rate_limit.js';

describe('rate limit', () => {
  it('the phone is the first address, and what Google adds the last', () => {
    expect(callerOf('1.1.1.1, 9.9.9.9', '10.0.0.1')).toEqual({ ip: '1.1.1.1', hop: '9.9.9.9' });
    expect(callerOf('9.9.9.9', '10.0.0.1')).toEqual({ ip: '9.9.9.9', hop: '9.9.9.9' });
    expect(callerOf(undefined, '10.0.0.1')).toEqual({ ip: '10.0.0.1', hop: '10.0.0.1' });
    expect(callerOf(' , ', undefined)).toEqual({ ip: 'unknown', hop: 'unknown' });
  });

  it('a new made-up address at every call does not go around it', () => {
    const own = new RateLimiter(2, 1, () => 0);
    const wide = new RateLimiter(5, 1, () => 0);
    const ask = (forwarded: string) => {
      const { ip, hop } = callerOf(forwarded, undefined);
      return guarded(own, wide, hop).allow(ip);
    };
    const passed = Array.from({ length: 20 }, (_, i) => ask(`8.8.8.${i}, 9.9.9.9`)).filter(Boolean);
    expect(passed).toHaveLength(5);
    // Someone else's address isn't held back by it.
    expect(ask('7.7.7.7')).toBe(true);
    expect(ask('7.7.7.7')).toBe(true);
    expect(ask('7.7.7.7')).toBe(false);
  });
});
