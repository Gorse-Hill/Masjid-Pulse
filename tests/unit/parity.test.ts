import { describe, it, expect } from 'vitest';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { computeAdhan } from '../../src/shared/prayertimes.js';
import type { CalcMethodKey, CalcSettings } from '../../src/shared/display.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const locations = JSON.parse(
  readFileSync(path.join(here, '../fixtures/parity-locations.json'), 'utf8'),
) as { id: string; name: string; lat: number; lng: number; tz: string; method: CalcMethodKey }[];

/** Key dates that exercise solstices, equinoxes, DST transitions and ordinary days. */
const KEY_DATES = [
  '2026-01-01',
  '2026-03-21', // equinox
  '2026-03-29', // DST start Europe / US
  '2026-06-21', // solstice
  '2026-09-22', // equinox
  '2026-10-25', // DST end Europe
  '2026-11-01', // DST end US
  '2026-12-21', // solstice
];

describe('adhan-js parity reference', () => {
  it('computes a stable minute for every location on key dates', () => {
    const results: Record<string, Record<string, string[]>> = {};

    for (const loc of locations) {
      const settings: CalcSettings = {
        latitude: loc.lat,
        longitude: loc.lng,
        timezone: loc.tz,
        method: loc.method,
        madhab: 'shafi',
        highLatitudeRule: 'auto',
      };
      results[loc.id] = {};
      for (const date of KEY_DATES) {
        const times = computeAdhan(settings, date);
        // Store HH:MM for fajr, dhuhr, asr, maghrib, isha
        results[loc.id][date] = times
          .filter((t) => t.key !== 'sunrise')
          .map((t) => {
            const m = t.minutes;
            const day = Math.floor(m / 1440);
            const mins = ((m % 1440) + 1440) % 1440;
            const h = String(Math.floor(mins / 60)).padStart(2, '0');
            const mm = String(mins % 60).padStart(2, '0');
            return day ? `${h}:${mm}+${day}` : `${h}:${mm}`;
          });
      }
    }

    // Smoke: every location produced 5 times for every key date
    for (const loc of locations) {
      for (const date of KEY_DATES) {
        expect(results[loc.id][date]).toHaveLength(5);
        for (const t of results[loc.id][date]) {
          expect(t).toMatch(/^\d{2}:\d{2}(\+\d)?$/);
        }
      }
    }

    // Write golden file for the Dart side (optional, comment out in CI if desired)
    // writeFileSync(path.join(here, '../fixtures/parity-golden.json'), JSON.stringify(results, null, 2));
    expect(Object.keys(results)).toHaveLength(12);
  });
});
