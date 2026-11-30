import { Router } from 'express';
import type { Ctx } from './context.js';
import { displaySnapshotFor, refreshSnapshotIfStale } from '../services/snapshot.js';
import { HttpError } from '../middleware/errors.js';
import { limiter } from '../middleware/rateLimit.js';

/**
 * Public endpoints for the worshipper app (no authentication).
 * GET /api/public/mosques/:id/snapshot
 */
export function publicRouter({ db, config }: Ctx): Router {
  const r = Router();

  const setCors = (res: import('express').Response) => {
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  };

  r.get(
    '/mosques/:id/snapshot',
    limiter('public-snapshot', { windowMs: 60_000, max: 60 }),
    (req, res) => {
      setCors(res);

      const id = Number(req.params.id);
      if (!Number.isInteger(id) || id <= 0) {
        throw new HttpError(400, 'Invalid mosque id');
      }

      // On-demand rolling refresh when the published window is running low.
      refreshSnapshotIfStale(db, id, config.now());

      const result = displaySnapshotFor(db, id);
      if (!result) {
        throw new HttpError(404, 'No published snapshot available');
      }

      const known = Number(req.query.version);
      if (Number.isInteger(known) && known === result.snapshot.version) {
        res.setHeader('Cache-Control', 'public, max-age=60');
        res.json({ unchanged: true, version: known, paused: result.paused });
        return;
      }

      // Public payload: strip private fields (slides, donations, source).
      const { snapshot, paused } = result;
      const publicSnapshot = {
        version: snapshot.version,
        publishedAt: snapshot.publishedAt,
        paused,
        mosque: snapshot.mosque,
        days: snapshot.days,
        jummah: snapshot.jummah,
        announcements: snapshot.announcements,
      };

      res.setHeader('Cache-Control', 'public, max-age=60');
      res.json(publicSnapshot);
    },
  );

  // CORS preflight
  r.options('/mosques/:id/snapshot', (_req, res) => {
    setCors(res);
    res.sendStatus(204);
  });

  return r;
}
