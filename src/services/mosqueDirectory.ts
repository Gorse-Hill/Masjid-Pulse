import type { DB } from '../db/db.js';

const EARTH_RADIUS_KM = 6371.0088;
const KM_PER_DEGREE_LAT = 111.19;

export interface DirectoryQuery {
  lat?: number;
  lng?: number;
  radiusKm: number;
  q?: string;
  limit: number;
}

export interface DirectoryEntry {
  id: number;
  name: string;
  city: string | null;
  timezone: string;
  latitude: number;
  longitude: number;
  /** Null when the search has no position (name search only). */
  distanceKm: number | null;
}

interface Row {
  id: number;
  name: string;
  city: string | null;
  timezone: string;
  latitude: number;
  longitude: number;
}

export function haversineKm(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const rad = Math.PI / 180;
  const dLat = (lat2 - lat1) * rad;
  const dLng = (lng2 - lng1) * rad;
  const a = Math.sin(dLat / 2) ** 2 + Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dLng / 2) ** 2;
  return 2 * EARTH_RADIUS_KM * Math.asin(Math.min(1, Math.sqrt(a)));
}

/**
 * Public mosque directory. Lists mosques that have a position and at least one published snapshot,
 * so a mosque appears once its admin has published times. A bounding box in SQL narrows the rows,
 * then the exact haversine distance decides the result and the order.
 */
export function searchDirectory(db: DB, query: DirectoryQuery): DirectoryEntry[] {
  const where = [
    'm.latitude IS NOT NULL',
    'm.longitude IS NOT NULL',
    'EXISTS (SELECT 1 FROM display_snapshots s WHERE s.mosque_id = m.id)',
  ];
  const params: (string | number)[] = [];
  const { lat, lng, radiusKm } = query;
  const hasPosition = lat !== undefined && lng !== undefined;

  if (hasPosition) {
    const dLat = radiusKm / KM_PER_DEGREE_LAT;
    where.push('m.latitude BETWEEN ? AND ?');
    params.push(lat - dLat, lat + dLat);
    const cosLat = Math.cos((lat * Math.PI) / 180);
    // Near the poles or the date line the longitude box is skipped; the exact distance still filters.
    if (cosLat > 0.01) {
      const dLng = radiusKm / (KM_PER_DEGREE_LAT * cosLat);
      if (lng - dLng >= -180 && lng + dLng <= 180) {
        where.push('m.longitude BETWEEN ? AND ?');
        params.push(lng - dLng, lng + dLng);
      }
    }
  }

  const text = query.q?.trim().toLowerCase();
  if (text) {
    where.push("(instr(lower(m.name), ?) > 0 OR instr(lower(COALESCE(m.city, '')), ?) > 0)");
    params.push(text, text);
  }

  const rows = db
    .prepare(
      `SELECT m.id, m.name, m.city, m.timezone, m.latitude, m.longitude
       FROM mosques m WHERE ${where.join(' AND ')}`,
    )
    .all(...params) as Row[];

  const entries: DirectoryEntry[] = [];
  for (const row of rows) {
    const distanceKm = hasPosition ? haversineKm(lat, lng, row.latitude, row.longitude) : null;
    if (distanceKm !== null && distanceKm > radiusKm) continue;
    entries.push({ ...row, distanceKm: distanceKm === null ? null : Math.round(distanceKm * 100) / 100 });
  }
  entries.sort((a, b) => (a.distanceKm ?? 0) - (b.distanceKm ?? 0) || a.name.localeCompare(b.name));
  return entries.slice(0, query.limit);
}
