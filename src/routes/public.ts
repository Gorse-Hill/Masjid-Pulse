import { Router } from 'express';
import type { Request } from 'express';
import type { Ctx } from './context.js';
import { displaySnapshotFor, refreshSnapshotIfStale } from '../services/snapshot.js';
import { searchDirectory } from '../services/mosqueDirectory.js';
import { HttpError } from '../middleware/errors.js';
import { limiter } from '../middleware/rateLimit.js';

/** Reads one optional numeric query value; anything that is not a finite number in range is a 400. */
function numberParam(req: Request, name: string, min: number, max: number): number | undefined {
  const raw = req.query[name];
  if (raw === undefined || raw === '') return undefined;
  const value = typeof raw === 'string' ? Number(raw) : Number.NaN;
  if (!Number.isFinite(value) || value < min || value > max) {
    throw new HttpError(400, `${name} must be a number from ${min} to ${max}`);
  }
  return value;
}

/** Public, read-only endpoints for the worshipper app and website widgets. No login. */
export function publicRouter({ db, config }: Ctx): Router {
  const r = Router();

  // Every response (errors included) is readable from a browser; only GET is offered.
  r.use((req, res, next) => {
    res.setHeader('Access-Control-Allow-Origin', '*');
    if (req.method === 'OPTIONS') {
      res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
      res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
      res.setHeader('Access-Control-Max-Age', '600');
      res.sendStatus(204);
      return;
    }
    next();
  });

  /**
   * Mosque finder. Send lat and lng (nearest first, within radius_km, default 25, up to 100),
   * q (name or city), or both. Only mosques with published times are listed.
   */
  r.get('/mosques', limiter('public-directory', config.rateLimits.publicDirectory), (req, res) => {
    const lat = numberParam(req, 'lat', -90, 90);
    const lng = numberParam(req, 'lng', -180, 180);
    if ((lat === undefined) !== (lng === undefined)) throw new HttpError(400, 'Send lat and lng together');
    const q = typeof req.query.q === 'string' ? req.query.q.trim().slice(0, 80) : '';
    if (lat === undefined && !q) throw new HttpError(400, 'Send lat and lng, or q');
    const radiusKm = numberParam(req, 'radius_km', 0.1, 100) ?? 25;
    const limit = Math.floor(numberParam(req, 'limit', 1, 50) ?? 20);
    const mosques = searchDirectory(db, { lat, lng, radiusKm, q, limit });
    res.setHeader('Cache-Control', 'public, max-age=60');
    res.json({ mosques });
  });

  /**
   * Latest published times for one mosque: the public part of the TV snapshot. Slides, donation
   * details and the calculation source stay private. ?version=N answers {unchanged:true}.
   */
  r.get('/mosques/:id/snapshot', limiter('public-snapshot', config.rateLimits.publicSnapshot), (req, res) => {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) throw new HttpError(400, 'Invalid mosque id');

    // On-demand rolling refresh when the published window is running low. Throws 404 for an unknown mosque.
    refreshSnapshotIfStale(db, id, config.now());

    const result = displaySnapshotFor(db, id);
    if (!result) throw new HttpError(404, 'No published snapshot available');
    const { snapshot, paused } = result;

    res.setHeader('Cache-Control', 'public, max-age=60');
    const known = Number(req.query.version);
    if (Number.isInteger(known) && known === snapshot.version) {
      res.json({ unchanged: true, version: known, paused });
      return;
    }
    res.json({
      version: snapshot.version,
      publishedAt: snapshot.publishedAt,
      paused,
      mosque: snapshot.mosque,
      days: snapshot.days,
      jummah: snapshot.jummah,
      announcements: snapshot.announcements,
    });
  });

  return r;
}
