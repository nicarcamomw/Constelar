import { describe, expect, it } from 'vitest';

import { type Device, handleRacha, type RachaDeps, STALE_MS } from '../src/racha.js';
import { RateLimiter } from '../src/rate_limit.js';

const NOW = Date.UTC(2026, 11, 14, 22);

function deps(devices: Device[], gone: string[] = []) {
  const sent: { tokens: string[]; data: Record<string, string> }[] = [];
  const forgotten: string[][] = [];
  const d: RachaDeps = {
    verify: async (t) => (t === 'good' ? 'u1' : null),
    devices: async (uid) => (uid === 'u1' ? devices : []),
    send: async (tokens, data) => {
      sent.push({ tokens, data });
      return tokens.filter((t) => gone.includes(t));
    },
    forget: async (_uid, ids) => {
      forgotten.push(ids);
    },
    limiter: new RateLimiter(10, 10, () => NOW),
    now: () => NOW,
    log: () => {},
  };
  return { d, sent, forgotten };
}

const post = (body: unknown, authorization = 'Bearer good') => ({
  method: 'POST',
  authorization,
  body,
});

const phones: Device[] = [
  { id: 'aaaaaaaa11', token: 'tA', at: NOW - 1000 },
  { id: 'bbbbbbbb22', token: 'tB', at: NOW - 1000 },
  { id: 'cccccccc33', token: 'tC', at: NOW - STALE_MS - 1 },
];

describe('racha relay', () => {
  it('tells the other phones, not the one that lit, nor a forgotten one', async () => {
    const { d, sent } = deps(phones);
    const out = await handleRacha(post({ day: '2026-12-14', device: 'aaaaaaaa11' }), d);
    expect(out).toEqual({ status: 200, body: { sent: 1 } });
    expect(sent).toEqual([{ tokens: ['tB'], data: { type: 'racha', day: '2026-12-14' } }]);
  });

  it('a phone alone sends nothing', async () => {
    const { d, sent } = deps([phones[0]]);
    const out = await handleRacha(post({ day: '2026-12-14', device: 'aaaaaaaa11' }), d);
    expect(out.body).toEqual({ sent: 0 });
    expect(sent).toEqual([]);
  });

  it('takes off the list a phone whose address is gone', async () => {
    const { d, forgotten } = deps(phones, ['tB']);
    const out = await handleRacha(post({ day: '2026-12-14', device: 'aaaaaaaa11' }), d);
    expect(out.body).toEqual({ sent: 0 });
    expect(forgotten).toEqual([['bbbbbbbb22']]);
  });

  it('only for the signed-in Controller, with a sound request', async () => {
    const { d, sent } = deps(phones);
    expect((await handleRacha(post({}, 'Bearer bad'), d)).status).toBe(401);
    expect((await handleRacha(post({}, ''), d)).status).toBe(401);
    expect((await handleRacha({ ...post({}), method: 'GET' }, d)).status).toBe(405);
    for (const body of [
      { day: '14-12-2026', device: 'aaaaaaaa11' },
      { day: '2026-12-14', device: 'x' },
      { day: '2026-12-14', device: '../../other' },
      null,
    ]) {
      expect((await handleRacha(post(body), d)).status).toBe(400);
    }
    expect(sent).toEqual([]);
  });

  it('a script hammering it is stopped', async () => {
    const { d } = deps(phones);
    const statuses: number[] = [];
    for (let i = 0; i < 12; i++) {
      statuses.push((await handleRacha(post({ day: '2026-12-14', device: 'aaaaaaaa11' }), d)).status);
    }
    expect(statuses.slice(0, 10).every((s) => s === 200)).toBe(true);
    expect(statuses.slice(10)).toEqual([429, 429]);
  });

  it('a failing send is told, not thrown', async () => {
    const { d } = deps(phones);
    d.send = async () => {
      throw new Error('fcm down');
    };
    const out = await handleRacha(post({ day: '2026-12-14', device: 'aaaaaaaa11' }), d);
    expect(out.status).toBe(500);
  });
});
