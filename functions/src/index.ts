import { fileURLToPath } from 'node:url';

import { initializeApp } from 'firebase-admin/app';
import { getAppCheck } from 'firebase-admin/app-check';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { logger } from 'firebase-functions';
import { defineSecret } from 'firebase-functions/params';
import { onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';

import { type AppCheckDeps, admits, appCheckMode } from './app_check.js';
import { TtlCache } from './cache.js';
import { guidesIn } from './guide.js';
import { handleIgdb, type IgdbResponse } from './handler.js';
import { type Fetch, TwitchToken } from './igdb.js';
import { callerOf, guarded, RateLimiter } from './rate_limit.js';
import { handleTmdb, type ImdbRating, type TmdbResponse } from './tmdb_handler.js';
import { httpDownload, ImdbRatings } from './imdb_ratings.js';
import { deletionPage } from './account_page.js';
import { privacyPage } from './privacy_page.js';
import { metadataToken, type TranslationStore, Translator } from './translate.js';
import { projectId, wakeUp } from './waker.js';
import { type Device, handleRacha } from './racha.js';

initializeApp();

/** Twitch app credentials for IGDB: in Secret Manager, never in the app. */
const twitchClientId = defineSecret('TWITCH_CLIENT_ID');
const twitchClientSecret = defineSecret('TWITCH_CLIENT_SECRET');

/**
 * Steam's Web API key, to bring a library from there. As Sunny's (below), it
 * is only declared once it exists: the workflow writes STEAM=true to
 * functions/.env when DEPLOY_STEAM is on (docs/FIREBASE.md).
 */
const steamKey = process.env.STEAM === 'true' ? defineSecret('STEAM_API_KEY') : null;

const timedFetch: Fetch = (url, init) => fetch(url, { ...init, signal: AbortSignal.timeout(10000) });

// Per instance: the token, popular answers, and a bucket per caller.
const token = new TwitchToken(timedFetch, () => twitchClientId.value(), () => twitchClientSecret.value());
const cache = new TtlCache<IgdbResponse>(3000);
// Searches as you type (debounced in the app): generous, but not a firehose.
const limiter = new RateLimiter(60, 120);
// All that comes through one address (callerOf), however it signs itself.
const wideLimiter = new RateLimiter(600, 1200);
// A Steam library is a dozen questions to IGDB: a few in a row, no more.
const steamLimiter = new RateLimiter(6, 6);
const steamWideLimiter = new RateLimiter(60, 60);

/** Who is let in: APP_CHECK in functions/.env, from the repository variable. */
const appCheck = (name: 'igdb' | 'tmdb'): AppCheckDeps => ({
  mode: appCheckMode(process.env.APP_CHECK),
  verify: (t) => getAppCheck().verifyToken(t),
  log: (verdict, path) => logger.info(`app-check ${name} ${verdict}`, { path }),
});

/** Translated summaries, kept for good: only the functions read or write them. */
const translationStore: TranslationStore = {
  async get(key) {
    const doc = await getFirestore().collection('translations').doc(key).get();
    const text = doc.get('text');
    return typeof text === 'string' ? text : null;
  },
  async set(key, text) {
    await getFirestore().collection('translations').doc(key).set({ text, at: Date.now() });
  },
  spend(month, letters, most) {
    const db = getFirestore();
    const doc = db.collection('translations').doc(`letters-${month}`);
    return db.runTransaction(async (t) => {
      const was = Number((await t.get(doc)).get('letters') ?? 0);
      if (letters > 0 && was + letters > most) return false;
      t.set(doc, { letters: Math.max(0, was + letters), at: Date.now() });
      return true;
    });
  },
};
const translator = new Translator(timedFetch, metadataToken(timedFetch), translationStore);

/** Beside lib/, where the deploy leaves them. */
const guides = guidesIn(fileURLToPath(new URL('../guias', import.meta.url)));

/**
 * https://us-central1-<project>.cloudfunctions.net/igdb/search?q=...
 * https://us-central1-<project>.cloudfunctions.net/igdb/game?id=...
 * https://us-central1-<project>.cloudfunctions.net/igdb/similar?id=...
 * https://us-central1-<project>.cloudfunctions.net/igdb/trending
 */
export const igdb = onRequest(
  {
    region: 'us-central1',
    secrets: [twitchClientId, twitchClientSecret, ...(steamKey ? [steamKey] : [])],
    // IGDB allows 4 requests a second per app: few instances keep us under
    // it and keep the per-instance cache meaningful.
    maxInstances: 3,
    concurrency: 80,
    memory: '256MiB',
    timeoutSeconds: 20,
    invoker: 'public',
  },
  async (req, res) => {
    const query: Record<string, string> = {};
    for (const [k, v] of Object.entries(req.query)) {
      if (typeof v === 'string') query[k] = v;
    }
    const vouched = req.header('X-Firebase-AppCheck');
    if (!(await admits('igdb', { method: req.method, path: req.path, query, token: vouched }, appCheck('igdb')))) {
      res.set('Cache-Control', 'no-store');
      res.status(401).json({ error: 'app-check' });
      return;
    }
    const { ip, hop } = callerOf(req.header('X-Forwarded-For'), req.ip);
    const out = await handleIgdb(
      {
        method: req.method,
        path: req.path,
        query,
        ip,
      },
      {
        fetch: timedFetch,
        token,
        clientId: () => twitchClientId.value(),
        cache,
        limiter: guarded(limiter, wideLimiter, hop),
        log: (msg, err) => logger.error(msg, err),
        translator,
        guides,
        steamKey: steamKey ? () => steamKey.value() : undefined,
        steamLimiter: guarded(steamLimiter, steamWideLimiter, hop),
      },
    );
    res.set('Access-Control-Allow-Origin', '*');
    res.set('Access-Control-Allow-Methods', 'GET, OPTIONS');
    if (out.maxAge > 0) res.set('Cache-Control', `public, max-age=${out.maxAge}`);
    if (typeof out.body === 'string') res.status(out.status).send(out.body);
    else res.status(out.status).json(out.body);
  },
);

// Firebase asks on every deploy, even one --only igdb, for each secret the
// code declares. So Sunny's movies (tmdb and its secrets) only exist once
// their keys do: the workflow writes SUNNY_MOVIES=true to functions/.env
// when DEPLOY_TMDB is on, and the deployed functions keep it.
const sunnyMovies = process.env.SUNNY_MOVIES === 'true';

/** TMDB's read token (or API key) and OMDb's key, for Sunny's movies. */
const tmdbCredential = sunnyMovies ? defineSecret('TMDB_API_KEY') : null;
const omdbKey = sunnyMovies ? defineSecret('OMDB_API_KEY') : null;

const tmdbCache = new TtlCache<TmdbResponse>(3000);
const imdbCache = new TtlCache<ImdbRating>(5000);
const tmdbLimiter = new RateLimiter(60, 120);
const tmdbWideLimiter = new RateLimiter(600, 1200);
// IMDb's daily ratings file, read once per instance and day.
const imdbRatings = new ImdbRatings(httpDownload);
// Read as soon as an instance starts (the despertador's ping starts them),
// not when the first ficha asks: that one would wait for it. Only running
// in the cloud, never while a deploy reads this file.
if (sunnyMovies && process.env.K_SERVICE) {
  imdbRatings.get('tt0000001', 0).catch(() => {});
}

/**
 * https://us-central1-<project>.cloudfunctions.net/tmdb/search?q=...&lang=es
 * https://us-central1-<project>.cloudfunctions.net/tmdb/movie?id=...&lang=es&region=CL
 * https://us-central1-<project>.cloudfunctions.net/tmdb/similar?id=...
 * https://us-central1-<project>.cloudfunctions.net/tmdb/trending
 */
export const tmdb =
  tmdbCredential && omdbKey
    ? onRequest(
        {
          region: 'us-central1',
          secrets: [tmdbCredential, omdbKey],
          maxInstances: 3,
          concurrency: 80,
          // IMDb's ratings take ~16 MB more, plus room to read the file.
          memory: '512MiB',
          timeoutSeconds: 20,
          invoker: 'public',
        },
        async (req, res) => {
          const query: Record<string, string> = {};
          for (const [k, v] of Object.entries(req.query)) {
            if (typeof v === 'string') query[k] = v;
          }
          const vouched = req.header('X-Firebase-AppCheck');
          if (!(await admits('tmdb', { method: req.method, path: req.path, query, token: vouched }, appCheck('tmdb')))) {
            res.set('Cache-Control', 'no-store');
            res.status(401).json({ error: 'app-check' });
            return;
          }
          const { ip, hop } = callerOf(req.header('X-Forwarded-For'), req.ip);
          const out = await handleTmdb(
            {
              method: req.method,
              path: req.path,
              query,
              ip,
            },
            {
              fetch: timedFetch,
              credential: () => tmdbCredential.value(),
              imdb: imdbRatings,
              omdbKey: () => omdbKey.value(),
              cache: tmdbCache,
              imdbCache,
              limiter: guarded(tmdbLimiter, tmdbWideLimiter, hop),
              log: (msg, err) => logger.error(msg, err),
            },
          );
          res.set('Access-Control-Allow-Origin', '*');
          res.set('Access-Control-Allow-Methods', 'GET, OPTIONS');
          if (out.maxAge > 0) res.set('Cache-Control', `public, max-age=${out.maxAge}`);
          if (typeof out.body === 'string') res.status(out.status).send(out.body);
          else res.status(out.status).json(out.body);
        },
      )
    : undefined;

/**
 * https://us-central1-<project>.cloudfunctions.net/cuenta
 * The public pages Google Play asks for: how to delete an account and its
 * data, and at /cuenta/privacidad the privacy policy. The contact comes from SUPPORT_EMAIL (functions/.env, written by the
 * workflow from the repository variable of the same name).
 */
export const cuenta = onRequest(
  {
    region: 'us-central1',
    maxInstances: 1,
    // Every function loads the whole codebase (~95 MB on start): 128 MiB, and
    // its share of CPU, left too little to start in time.
    memory: '256MiB',
    timeoutSeconds: 10,
    invoker: 'public',
  },
  (req, res) => {
    res.set('Cache-Control', 'public, max-age=3600');
    res.set('Content-Type', 'text/html; charset=utf-8');
    const page = /^\/privacidad\/?$/.test(req.path) ? privacyPage : deletionPage;
    res.status(200).send(page(process.env.SUPPORT_EMAIL ?? ''));
  },
);

// A Controller's phones: a day lit tells the others, once a day each.
const rachaLimiter = new RateLimiter(10, 10);
/** Push addresses that no longer exist: the phone is taken off the list. */
const GONE = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

/**
 * https://us-central1-<project>.cloudfunctions.net/racha (POST, ID token)
 * The streak lit on one phone: the Controller's other phones take back
 * that night's call (functions/src/racha.ts). Asleep but for that.
 */
export const racha = onRequest(
  {
    region: 'us-central1',
    maxInstances: 3,
    concurrency: 40,
    // As cuenta: 128 MiB is too little to start the codebase in time.
    memory: '256MiB',
    timeoutSeconds: 15,
    invoker: 'public',
  },
  async (req, res) => {
    const devices = (uid: string) =>
      getFirestore().collection('users').doc(uid).collection('devices');
    const out = await handleRacha(
      { method: req.method, authorization: req.header('Authorization'), body: req.body },
      {
        verify: async (token) => (await getAuth().verifyIdToken(token)).uid,
        devices: async (uid) =>
          (await devices(uid).get()).docs.map(
            (d): Device => ({
              id: d.id,
              token: typeof d.get('token') === 'string' ? d.get('token') : '',
              at: typeof d.get('at') === 'number' ? d.get('at') : 0,
            }),
          ),
        send: async (tokens, data) => {
          const sent = await getMessaging().sendEachForMulticast({
            tokens,
            data,
            // Quiet (data only) but on time, also in battery saving; no use
            // past the night it's about.
            android: { priority: 'high', ttl: 12 * 60 * 60 * 1000 },
          });
          return sent.responses.flatMap((r, i) =>
            !r.success && GONE.has(r.error?.code ?? '') ? [tokens[i]] : [],
          );
        },
        forget: async (uid, ids) => {
          await Promise.all(ids.map((id) => devices(uid).doc(id).delete()));
        },
        limiter: rachaLimiter,
        now: Date.now,
        log: (msg, err) => logger.error(msg, err),
      },
    );
    res.status(out.status).json(out.body);
  },
);

/**
 * The despertador: every 15 minutes, igdb's and tmdb's first lists, so they
 * are rarely asleep when someone searches (functions/src/waker.ts). Needs
 * Cloud Scheduler: the workflow writes WAKER=true to functions/.env unless
 * DEPLOY_WAKER=false (docs/FIREBASE.md, "Despertador").
 */
export const despertador =
  process.env.WAKER === 'true'
    ? onSchedule(
        {
          schedule: 'every 15 minutes',
          region: 'us-central1',
          // As cuenta: 128 MiB is too little to start the codebase in time.
          memory: '256MiB',
          cpu: 'gcf_gen1',
          timeoutSeconds: 30,
          retryCount: 0,
        },
        async () => {
          const project = projectId(process.env);
          if (!project) {
            logger.warn('despertador: no project id');
            return;
          }
          const done = await wakeUp(timedFetch, project, sunnyMovies ? ['igdb', 'tmdb'] : ['igdb']);
          logger.info(`despertador: ${done.join(', ')}`);
        },
      )
    : undefined;
