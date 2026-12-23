import { describe, expect, it } from 'vitest';

import { type AppCheckMode, admits, appCheckMode } from '../src/app_check.js';
import { WAKE_PATHS } from '../src/waker.js';

const log: string[] = [];
const deps = (mode: AppCheckMode) => ({
  mode,
  verify: async (t: string) => {
    if (t === 'good') return {};
    if (t === 'keys') throw Object.assign(new Error('keys'), { cause: { code: 'key-fetch-error' } });
    throw new Error('bad');
  },
  log: (v: string, path: string) => log.push(`${v} ${path}`),
});
const search = (token?: string) => ({ method: 'GET', path: '/search', query: { q: 'zelda' }, token });

describe('App Check', () => {
  it('watches unless told otherwise', () => {
    expect(appCheckMode(undefined)).toBe('watch');
    expect(appCheckMode('')).toBe('watch');
    expect(appCheckMode('whatever')).toBe('watch');
    expect(appCheckMode(' Enforce ')).toBe('enforce');
    expect(appCheckMode('off')).toBe('off');
  });

  it('watching, everyone goes through and the log tells them apart, never what they searched', async () => {
    log.length = 0;
    for (const t of [undefined, 'forged', 'good']) expect(await admits('igdb', search(t), deps('watch'))).toBe(true);
    expect(log).toEqual(['missing /search', 'bad /search', 'ok /search']);
  });

  it('enforcing, only the app; and everyone if Google cannot say', async () => {
    expect(await admits('igdb', search(), deps('enforce'))).toBe(false);
    expect(await admits('igdb', search('forged'), deps('enforce'))).toBe(false);
    expect(await admits('igdb', search('good'), deps('enforce'))).toBe(true);
    expect(await admits('igdb', search('keys'), deps('enforce'))).toBe(true);
    expect(await admits('igdb', { ...search(), method: 'OPTIONS' }, deps('enforce'))).toBe(true);
    expect(await admits('igdb', search(), deps('off'))).toBe(true);
  });

  it('enforcing, the despertador still gets in, and nothing beside what it asks', async () => {
    for (const name of ['igdb', 'tmdb'] as const) {
      for (const wake of WAKE_PATHS[name]) {
        const url = new URL(wake, 'https://x');
        const visit = { method: 'GET', path: url.pathname, query: Object.fromEntries(url.searchParams), token: undefined };
        expect(await admits(name, visit, deps('enforce'))).toBe(true);
        expect(await admits(name, { ...visit, query: { ...visit.query, limit: '7' } }, deps('enforce'))).toBe(false);
        expect(await admits(name, { ...visit, query: { ...visit.query, x: '1' } }, deps('enforce'))).toBe(false);
      }
    }
  });

  it("tells a Google that can't be reached from a forged token, with the real SDK", async () => {
    const { initializeApp, deleteApp } = await import('firebase-admin/app');
    const { getAppCheck } = await import('firebase-admin/app-check');
    const b64 = (o: object) => Buffer.from(JSON.stringify(o)).toString('base64url');
    const forged = `${b64({ alg: 'RS256', kid: 'k' })}.${b64({
      aud: ['projects/demo'],
      iss: 'https://firebaseappcheck.googleapis.com/1',
      sub: 'app',
    })}.c2ln`;
    const app = initializeApp({ projectId: 'demo' }, 'check');
    const verify = (t: string) => getAppCheck(app).verifyToken(t);
    const seen: string[] = [];
    const real = { mode: 'enforce' as const, verify, log: (v: string) => seen.push(v) };
    await admits('igdb', search('not a token'), real);
    expect(seen).toEqual(['bad']);
    const real2 = await admits('igdb', search(forged), real);
    // Google answers here: no such key. Without a connection: unknown.
    expect(seen[1] === 'bad' ? real2 === false : seen[1] === 'unknown' && real2).toBe(true);
    await deleteApp(app);
  }, 15000);
});
