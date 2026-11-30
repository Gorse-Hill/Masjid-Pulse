import { Router } from 'express';
import type { Ctx } from './context.js';
import { limiter } from '../middleware/rateLimit.js';
import { HttpError } from '../middleware/errors.js';

/**
 * Public mosque directory.
 * GET /api/public/mosques?lat=&lng=&radius_km=&q=
 */
export function directoryRouter({ db }: Ctx): Router {
  const r = Router();

  r.get(
    '/mosques',
    limiter('directory', { windowMs: 60_000, max: 30 }),
    (req, res) => {
      const lat = Number(req.query.lat);
      const lng = Number(req.query.lng);
      const radiusKm = Number(req.query.radius_km ?? 10);
      const q = String(req.query.q ?? '').trim();

      if (!Number.isFinite(lat) || lat < -90 || lat > 90) {
        throw new HttpError(400, 'lat is required and must be between -90 and 90');
      }
      if (!Number.isFinite(lng) || lng < -180 || lng > 180) {
        throw new HttpError(400, 'lng is required and must be between -180 and 180');
      }

      // Simple bounding-box + haversine filter. Good enough until PostGIS.
      const delta = radiusKm / 111; // rough degrees
      const rows = db
        .prepare(
          `SELECT id, name, city, timezone, latitude, longitude
           FROM mosques
           WHERE latitude IS NOT NULL AND longitude IS NOT NULL
             AND latitude BETWEEN ? AND ?
             AND longitude BETWEEN ? AND ?
             AND (? = '' OR name LIKE ? OR city LIKE ?)
           LIMIT 50`,
        )
        .all(
          lat - delta,
          lat + delta,
          lng - delta,
          lng + delta,
          q,
          `%${q}%`,
          `%${q}%`,
        ) as {
        id: number;
        name: string;
        city: string | null;
        timezone: string;
        latitude: number;
        longitude: number;
      }[];

      const results = rows
        .map((m) => {
          const d = haversine(lat, lng, m.latitude, m.longitude);
          return { ...m, distanceKm: Math.round(d * 10) / 10 };
        })
        .filter((m) => m.distanceKm <= radiusKm)
        .sort((a, b) => a.distanceKm - b.distanceKm);

      res.setHeader('Cache-Control', 'public, max-age=30');
      res.json({ results });
    },
  );

  return r;
}

function haversine(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const R = 6371;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function toRad(d: number): number {
  return (d * Math.PI) / 180;
}
