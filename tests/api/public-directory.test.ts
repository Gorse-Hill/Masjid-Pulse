import { beforeEach, describe, expect, it } from 'vitest';
import request from 'supertest';
import { DAY, RELAXED_LIMITS, type TestEnv, auth, makeEnv, registerMosque } from '../helpers.js';

let env: TestEnv;
beforeEach(() => {
  env = makeEnv();
});

// Hargeisa centre, a point about 3 km north of it, and Mogadishu (about 1,000 km away).
const HARGEISA = { lat: 9.56, lng: 44.065 };

async function addMosque(mosqueName: string, position: { lat: number; lng: number } | null, publish = true) {
  const { token, mosqueId } = await registerMosque(env, { mosqueName });
  if (position) {
    env.db
      .prepare('UPDATE mosques SET latitude = ?, longitude = ? WHERE id = ?')
      .run(position.lat, position.lng, mosqueId);
  }
  if (publish) {
    const m = `/api/mosques/${mosqueId}`;
    await request(env.app).put(`${m}/prayers/2026-10-11`).set(auth(token)).send(DAY).expect(200);
    await request(env.app).post(`${m}/publish`).set(auth(token)).expect(201);
  }
  return mosqueId;
}

async function seedHargeisa() {
  const a = await addMosque('Al-Iimaan Hargeisa', HARGEISA);
  const b = await addMosque('Sahal Masjid Hargeisa', { lat: 9.587, lng: 44.065 });
  const c = await addMosque('Hormuud Masjid Mogadishu', { lat: 2.0469, lng: 45.3182 });
  await addMosque('Unpublished Masjid', HARGEISA, false);
  await addMosque('No Position Masjid', null);
  return { a, b, c };
}

describe('GET /api/public/mosques (finder)', () => {
  it('lists published mosques inside the radius, nearest first, with distances', async () => {
    const { a, b } = await seedHargeisa();
    const res = await request(env.app)
      .get(`/api/public/mosques?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&radius_km=5`)
      .expect(200);
    expect(res.headers['cache-control']).toBe('public, max-age=60');
    expect(res.headers['access-control-allow-origin']).toBe('*');
    const found = res.body.mosques as { id: number; distanceKm: number }[];
    expect(found.map((m) => m.id)).toEqual([a, b]);
    expect(found[0].distanceKm).toBeLessThan(0.05);
    expect(found[1].distanceKm).toBeGreaterThan(2.8);
    expect(found[1].distanceKm).toBeLessThan(3.2);
  });

  it('narrows with radius_km and leaves out unpublished mosques and mosques with no position', async () => {
    const { a } = await seedHargeisa();
    const res = await request(env.app)
      .get(`/api/public/mosques?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&radius_km=1`)
      .expect(200);
    expect(res.body.mosques.map((m: { id: number }) => m.id)).toEqual([a]);
    const wide = await request(env.app)
      .get(`/api/public/mosques?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&radius_km=100`)
      .expect(200);
    const names = wide.body.mosques.map((m: { name: string }) => m.name);
    expect(names).not.toContain('Unpublished Masjid');
    expect(names).not.toContain('No Position Masjid');
    expect(names).not.toContain('Hormuud Masjid Mogadishu');
  });

  it('finds mosques by name or city with no position, and combines q with a position', async () => {
    const { b, c } = await seedHargeisa();
    const byName = await request(env.app).get('/api/public/mosques?q=sahal').expect(200);
    expect(byName.body.mosques).toEqual([expect.objectContaining({ id: b, distanceKm: null })]);
    const withPosition = await request(env.app)
      .get(`/api/public/mosques?q=masjid&lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&radius_km=100`)
      .expect(200);
    expect(withPosition.body.mosques.map((m: { id: number }) => m.id)).toEqual([b]);
    const far = await request(env.app).get('/api/public/mosques?q=MOGADISHU').expect(200);
    expect(far.body.mosques.map((m: { id: number }) => m.id)).toEqual([c]);
  });

  it('treats % and _ in q as plain characters', async () => {
    await seedHargeisa();
    const res = await request(env.app).get('/api/public/mosques?q=%25').expect(200);
    expect(res.body.mosques).toEqual([]);
  });

  it('returns 400 for missing or invalid search values', async () => {
    const bad = [
      '',
      '?lat=9.5',
      '?lng=44',
      '?lat=abc&lng=44',
      '?lat=91&lng=44',
      '?lat=9.5&lng=181',
      `?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&radius_km=0`,
      `?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&radius_km=101`,
      `?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&limit=0`,
      '?q=',
    ];
    for (const query of bad) {
      await request(env.app).get(`/api/public/mosques${query}`).expect(400);
    }
  });

  it('caps the result count at limit', async () => {
    for (let i = 0; i < 3; i++) await addMosque(`Masjid ${i}`, { lat: 9.56 + i * 0.001, lng: 44.065 });
    const res = await request(env.app)
      .get(`/api/public/mosques?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&limit=2`)
      .expect(200);
    expect(res.body.mosques).toHaveLength(2);
  });

  it('returns a mosque within 5 km in under a second with 5,000 mosques listed', async () => {
    const near = await addMosque('Near Masjid', { lat: 9.58, lng: 44.07 });
    const insertMosque = env.db.prepare(
      'INSERT INTO mosques (name, timezone, latitude, longitude) VALUES (?, ?, ?, ?)',
    );
    const insertSnapshot = env.db.prepare(
      `INSERT INTO display_snapshots (mosque_id, version, payload, source_revision, published_at)
       VALUES (?, 1, '{}', 1, '2026-10-11T00:00:00.000Z')`,
    );
    env.db.transaction(() => {
      for (let i = 0; i < 5000; i++) {
        const lat = -60 + ((i * 7919) % 12000) / 100;
        const lng = -170 + ((i * 104729) % 34000) / 100;
        const info = insertMosque.run(`Bulk ${i}`, 'UTC', lat, lng);
        insertSnapshot.run(Number(info.lastInsertRowid));
      }
    })();
    const started = performance.now();
    const res = await request(env.app)
      .get(`/api/public/mosques?lat=${HARGEISA.lat}&lng=${HARGEISA.lng}&radius_km=5`)
      .expect(200);
    const elapsedMs = performance.now() - started;
    expect(res.body.mosques.map((m: { id: number }) => m.id)).toContain(near);
    expect(elapsedMs).toBeLessThan(1000);
  });

  it('limits requests per client', async () => {
    const tight = makeEnv(undefined, undefined, {
      rateLimits: { ...RELAXED_LIMITS, publicDirectory: { windowMs: 60_000, max: 1 } },
    });
    await request(tight.app).get('/api/public/mosques?q=x').expect(200);
    await request(tight.app).get('/api/public/mosques?q=x').expect(429);
  });
});
