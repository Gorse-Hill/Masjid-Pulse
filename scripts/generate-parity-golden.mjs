#!/usr/bin/env node
/**
 * Generates a full-year golden file for the adhan parity test.
 * Run: node scripts/generate-parity-golden.mjs
 * Output: tests/fixtures/parity-golden.json
 */
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { computeAdhan } from '../src/shared/prayertimes.ts';

const here = path.dirname(fileURLToPath(import.meta.url));
const locations = JSON.parse(
  readFileSync(path.join(here, '../tests/fixtures/parity-locations.json'), 'utf8'),
);

function pad(n) {
  return String(n).padStart(2, '0');
}

function formatMinutes(m) {
  const day = Math.floor(m / 1440);
  const mins = ((m % 1440) + 1440) % 1440;
  const h = pad(Math.floor(mins / 60));
  const mm = pad(mins % 60);
  return day ? `${h}:${mm}+${day}` : `${h}:${mm}`;
}

function allDates(year) {
  const out = [];
  const start = new Date(Date.UTC(year, 0, 1));
  const end = new Date(Date.UTC(year + 1, 0, 1));
  for (let d = start; d < end; d.setUTCDate(d.getUTCDate() + 1)) {
    out.push(d.toISOString().slice(0, 10));
  }
  return out;
}

const year = 2026;
const dates = allDates(year);
const golden = {};

for (const loc of locations) {
  const settings = {
    latitude: loc.lat,
    longitude: loc.lng,
    timezone: loc.tz,
    method: loc.method,
    madhab: 'shafi',
    highLatitudeRule: 'auto',
  };
  golden[loc.id] = {};
  for (const date of dates) {
    try {
      const times = computeAdhan(settings, date);
      golden[loc.id][date] = times
        .filter((t) => t.key !== 'sunrise')
        .map((t) => formatMinutes(t.minutes));
    } catch {
      golden[loc.id][date] = null;
    }
  }
}

const outPath = path.join(here, '../tests/fixtures/parity-golden.json');
writeFileSync(outPath, JSON.stringify(golden));
console.log(`Wrote ${outPath} (${dates.length} days × ${locations.length} locations)`);
