/**
 * Parity fixture for the Athan gate: adhan-js results (the exact code path the server publishes
 * from) for 12 locations in 8 time zones, every day of one calendar year. The Flutter test
 * mobile/test/parity_test.dart recomputes the same days with adhan-dart and compares them.
 *
 *   npm run parity:fixture                       -> mobile/test/fixtures/parity.json (year 2026)
 *   tsx scripts/parity-fixture.ts out.json 2027  -> custom path and year
 */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { Coordinates, HighLatitudeRule } from 'adhan';
import type { CalcMethodKey, CalcSettings } from '../src/shared/display.js';
import { computeAdhan, computeAdhanInstants } from '../src/shared/prayertimes.js';

export const PARITY_KEYS = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'] as const;

interface LocationSpec {
  id: string;
  name: string;
  latitude: number;
  longitude: number;
  timezone: string;
  method: CalcMethodKey;
  madhab: 'shafi' | 'hanafi';
}

export const PARITY_LOCATIONS: LocationSpec[] = [
  {
    id: 'hargeisa',
    name: 'Hargeisa',
    latitude: 9.56,
    longitude: 44.065,
    timezone: 'Africa/Mogadishu',
    method: 'MWL',
    madhab: 'shafi',
  },
  {
    id: 'mogadishu',
    name: 'Mogadishu',
    latitude: 2.0469,
    longitude: 45.3182,
    timezone: 'Africa/Mogadishu',
    method: 'MWL',
    madhab: 'shafi',
  },
  {
    id: 'london',
    name: 'London',
    latitude: 51.5072,
    longitude: -0.1276,
    timezone: 'Europe/London',
    method: 'MoonsightingCommittee',
    madhab: 'shafi',
  },
  {
    id: 'birmingham',
    name: 'Birmingham',
    latitude: 52.4862,
    longitude: -1.8904,
    timezone: 'Europe/London',
    method: 'MWL',
    madhab: 'hanafi',
  },
  {
    id: 'oslo',
    name: 'Oslo',
    latitude: 59.9139,
    longitude: 10.7522,
    timezone: 'Europe/Oslo',
    method: 'MWL',
    madhab: 'shafi',
  },
  {
    id: 'tromso',
    name: 'Tromso',
    latitude: 69.6492,
    longitude: 18.9553,
    timezone: 'Europe/Oslo',
    method: 'MWL',
    madhab: 'shafi',
  },
  {
    id: 'new_york',
    name: 'New York',
    latitude: 40.7128,
    longitude: -74.006,
    timezone: 'America/New_York',
    method: 'NorthAmerica',
    madhab: 'shafi',
  },
  {
    id: 'boston',
    name: 'Boston',
    latitude: 42.3601,
    longitude: -71.0589,
    timezone: 'America/New_York',
    method: 'NorthAmerica',
    madhab: 'hanafi',
  },
  {
    id: 'los_angeles',
    name: 'Los Angeles',
    latitude: 34.0522,
    longitude: -118.2437,
    timezone: 'America/Los_Angeles',
    method: 'NorthAmerica',
    madhab: 'shafi',
  },
  {
    id: 'dubai',
    name: 'Dubai',
    latitude: 25.2048,
    longitude: 55.2708,
    timezone: 'Asia/Dubai',
    method: 'Dubai',
    madhab: 'shafi',
  },
  {
    id: 'jakarta',
    name: 'Jakarta',
    latitude: -6.2088,
    longitude: 106.8456,
    timezone: 'Asia/Jakarta',
    method: 'Singapore',
    madhab: 'shafi',
  },
  {
    id: 'sydney',
    name: 'Sydney',
    latitude: -33.8688,
    longitude: 151.2093,
    timezone: 'Australia/Sydney',
    method: 'MWL',
    madhab: 'shafi',
  },
];

export interface ParityLocation extends LocationSpec {
  /** The high-latitude rule adhan-js resolves to for this position (the server's 'auto'). */
  highLatitudeRule: string;
  /**
   * One entry per day of the year. Each entry holds 12 numbers: for fajr, sunrise, dhuhr, asr,
   * maghrib, isha in that order, the UTC epoch minute and the local minutes after midnight of the
   * mosque's date (the value the server publishes; 1440+ means after midnight). Null when the
   * server cannot compute that day.
   */
  days: (number[] | null)[];
}

export interface ParityFixture {
  year: number;
  keys: readonly string[];
  locations: ParityLocation[];
}

function datesOfYear(year: number): string[] {
  const out: string[] = [];
  for (
    let d = new Date(Date.UTC(year, 0, 1));
    d.getUTCFullYear() === year;
    d.setUTCDate(d.getUTCDate() + 1)
  ) {
    out.push(d.toISOString().slice(0, 10));
  }
  return out;
}

export function buildParityFixture(year = 2026): ParityFixture {
  const dates = datesOfYear(year);
  const locations = PARITY_LOCATIONS.map((spec): ParityLocation => {
    const settings: CalcSettings = {
      latitude: spec.latitude,
      longitude: spec.longitude,
      timezone: spec.timezone,
      method: spec.method,
      madhab: spec.madhab,
      highLatitudeRule: 'auto',
    };
    const highLatitudeRule = HighLatitudeRule.recommended(new Coordinates(spec.latitude, spec.longitude));
    const days = dates.map((date) => {
      try {
        const instants = computeAdhanInstants(settings, date);
        const local = computeAdhan(settings, date);
        return PARITY_KEYS.flatMap((_key, i) => [
          Math.floor(instants[i].instant.getTime() / 60000),
          local[i].minutes,
        ]);
      } catch {
        return null;
      }
    });
    return { ...spec, highLatitudeRule, days };
  });
  return { year, keys: PARITY_KEYS, locations };
}

function main() {
  const out = process.argv[2] ?? 'mobile/test/fixtures/parity.json';
  const year = Number(process.argv[3] ?? 2026);
  const fixture = buildParityFixture(year);
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, JSON.stringify(fixture));
  const unavailable = fixture.locations.reduce((n, l) => n + l.days.filter((d) => d === null).length, 0);
  console.log(
    `Wrote ${out}: ${fixture.locations.length} locations, ${fixture.locations[0].days.length} days each, ` +
      `${unavailable} days the server could not compute`,
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) main();
