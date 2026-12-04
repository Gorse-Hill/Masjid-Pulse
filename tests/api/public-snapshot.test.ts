import { beforeEach, describe, expect, it } from 'vitest';
import request from 'supertest';
import { DAY, RELAXED_LIMITS, type TestEnv, auth, makeEnv, registerMosque } from '../helpers.js';

let env: TestEnv;
beforeEach(() => {
  env = makeEnv();
});

async function publishedMosque() {
  const { token, mosqueId } = await registerMosque(env);
  const m = `/api/mosques/${mosqueId}`;
  await request(env.app).put(`${m}/prayers/2026-10-11`).set(auth(token)).send(DAY).expect(200);
  await request(env.app).post(`${m}/publish`).set(auth(token)).expect(201);
  return { token, mosqueId };
}

describe('GET /api/public/mosques/:id/snapshot', () => {
  it('returns the latest published times with no login', async () => {
    const { mosqueId } = await publishedMosque();
    const res = await request(env.app).get(`/api/public/mosques/${mosqueId}/snapshot`).expect(200);
    expect(res.headers['cache-control']).toBe('public, max-age=60');
    expect(res.headers['access-control-allow-origin']).toBe('*');
    expect(res.body.version).toBe(1);
    expect(res.body.paused).toBe(false);
    expect(res.body.mosque).toMatchObject({ id: mosqueId, timezone: 'UTC' });
    expect(res.body.days[0]).toMatchObject({ date: '2026-10-11' });
    expect(res.body.days[0].prayers[1]).toMatchObject({ key: 'dhuhr', adhan: '12:30', iqamah: '13:00' });
  });

  it('keeps slides, donations and the calculation source out of the payload', async () => {
    const { mosqueId } = await publishedMosque();
    const res = await request(env.app).get(`/api/public/mosques/${mosqueId}/snapshot`).expect(200);
    expect(Object.keys(res.body).sort()).toEqual([
      'announcements',
      'days',
      'jummah',
      'mosque',
      'paused',
      'publishedAt',
      'version',
    ]);
  });

  it('answers unchanged, with the pause state, when the app holds the current version', async () => {
    const { mosqueId } = await publishedMosque();
    const res = await request(env.app).get(`/api/public/mosques/${mosqueId}/snapshot?version=1`).expect(200);
    expect(res.body).toEqual({ unchanged: true, version: 1, paused: false });
  });

  it('returns 404 before the first publish and for an unknown mosque, 400 for a bad id', async () => {
    const { mosqueId } = await registerMosque(env);
    await request(env.app).get(`/api/public/mosques/${mosqueId}/snapshot`).expect(404);
    await request(env.app).get('/api/public/mosques/99999/snapshot').expect(404);
    await request(env.app).get('/api/public/mosques/abc/snapshot').expect(400);
    await request(env.app).get('/api/public/mosques/0/snapshot').expect(400);
  });

  it('sends the CORS header on errors and answers preflight', async () => {
    const res = await request(env.app).get('/api/public/mosques/99999/snapshot').expect(404);
    expect(res.headers['access-control-allow-origin']).toBe('*');
    await request(env.app).options('/api/public/mosques/1/snapshot').expect(204);
  });

  it('limits requests per client', async () => {
    const tight = makeEnv(undefined, undefined, {
      rateLimits: { ...RELAXED_LIMITS, publicSnapshot: { windowMs: 60_000, max: 1 } },
    });
    await request(tight.app).get('/api/public/mosques/99999/snapshot').expect(404);
    await request(tight.app).get('/api/public/mosques/99999/snapshot').expect(429);
  });
});
