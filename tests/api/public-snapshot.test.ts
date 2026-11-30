import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import request from 'supertest';
import { createApp } from '../../src/app.js';
import { openDb, migrate } from '../../src/db/db.js';
import { publishSnapshot } from '../../src/services/snapshot.js';
import type { DB } from '../../src/db/db.js';
import type { Express } from 'express';

describe('GET /api/public/mosques/:id/snapshot', () => {
  let db: DB;
  let app: Express;
  let mosqueId: number;

  beforeAll(() => {
    db = openDb(':memory:');
    migrate(db);
    app = createApp(db);

    // Create a mosque and publish a snapshot
    const info = db
      .prepare(
        `INSERT INTO mosques (name, timezone) VALUES (?, ?)`,
      )
      .run('Test Mosque', 'Africa/Mogadishu');
    mosqueId = Number(info.lastInsertRowid);

    // Minimal prayer schedule so publish succeeds
    db.prepare(
      `INSERT INTO prayer_schedules (mosque_id, date, fajr_adhan, dhuhr_adhan, asr_adhan, maghrib_adhan, isha_adhan)
       VALUES (?, date('now'), '05:00', '12:00', '15:30', '18:00', '19:30')`,
    ).run(mosqueId);

    publishSnapshot(db, mosqueId, null, new Date());
  });

  afterAll(() => {
    db.close();
  });

  it('returns the published snapshot for a valid mosque', async () => {
    const res = await request(app).get(`/api/public/mosques/${mosqueId}/snapshot`);
    expect(res.status).toBe(200);
    expect(res.headers['cache-control']).toContain('max-age=60');
    expect(res.body.version).toBeGreaterThan(0);
    expect(res.body.mosque.name).toBe('Test Mosque');
    expect(res.body.days).toBeDefined();
    expect(res.body.slides).toBeUndefined();
    expect(res.body.donations).toBeUndefined();
    expect(res.body.source).toBeUndefined();
  });

  it('returns unchanged when version matches', async () => {
    const first = await request(app).get(`/api/public/mosques/${mosqueId}/snapshot`);
    const version = first.body.version;

    const res = await request(app).get(`/api/public/mosques/${mosqueId}/snapshot?version=${version}`);
    expect(res.status).toBe(200);
    expect(res.body.unchanged).toBe(true);
    expect(res.body.version).toBe(version);
  });

  it('returns 404 for an unknown mosque', async () => {
    const res = await request(app).get('/api/public/mosques/99999/snapshot');
    expect(res.status).toBe(404);
  });

  it('returns 400 for a non-numeric id', async () => {
    const res = await request(app).get('/api/public/mosques/abc/snapshot');
    expect(res.status).toBe(400);
  });
});
