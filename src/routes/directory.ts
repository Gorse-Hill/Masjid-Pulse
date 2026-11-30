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
      const radiusKm = Math.min(Number(req.query.radius_km ?? 10), 50);
      const q = String(req.query.q ?? '').trim();

      if (!Number.isFinite(lat) || lat < -90 || lat > 90) {
        throw new HttpError(400, 'lat is required and must be between -90 and 90');
      }
      if (!Number.isFinite(lng) || lng < -180 || lng > 180) {
        throw new HttpError(400, 'lng is required and must be between -180 and 180');
      }

      // Tighter bounding box using cosine of latitude for longitude delta.
      const latRad = toRad(lat);
      const cosLat = Math.cos(latRad);
      const latDelta = radiusKm / 111.0;
      const lngDelta = radiusKm / (111.0 * Math.max(cosLat, 0.01));

      const rows = db
        .prepare(
          `SELECT id, name, city, timezone, latitude, longitude
           FROM mosques
           WHERE latitude IS NOT NULL AND longitude IS NOT NULL
             AND latitude BETWEEN ? AND ?
             AND longitude BETWEEN ? AND ?
             AND (? = '' OR name LIKE ? OR city LIKE ?)
           LIMIT 100`,
        )
        .all(
          lat - latDelta,
          lat + latDelta,
          lng - lngDelta,
          lng + lngDelta,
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

      // Precompute query-point values for the haversine loop.
      const results = rows
        .map((m) => {
          const d = haversineFast(latRad, cosLat, lng, m.latitude, m.longitude);
          return { ...m, distanceKm: Math.round(d * 10) / 10 };
        })
        .filter((m) => m.distanceKm <= radiusKm)
        .sort((a, b) => a.distanceKm - b.distanceKm)
        .slice(0, 50);

      res.setHeader('Cache-Control', 'public, max-age=30');
      res.json({ results });
    },
  );

  return r;
}

/** Haversine with precomputed query latitude (radians + cosine). */
function haversineFast(
  lat1Rad: number,
  cosLat1: number,
  lon1: number,
  lat2: number,
  lon2: number,
): number {
  const R = 6371;
  const lat2Rad = toRad(lat2);
  const dLat = lat2Rad - lat1Rad;
  const dLon = toRad(lon2 - lon1);
  const sinDLat = Math.sin(dLat / 2);
  const sinDLon = Math.sin(dLon / 2);
  const a = sinDLat * sinDLat + cosLat1 * Math.cos(lat2Rad) * sinDLon * sinDLon;
  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

function toRad(d: number): number {
  return (d * Math.PI) / 180;
}
