import { describe, expect, it } from 'vitest';
import { PARITY_KEYS, PARITY_LOCATIONS, buildParityFixture } from '../../scripts/parity-fixture.js';

describe('Athan parity fixture', () => {
  const fixture = buildParityFixture(2026);

  it('covers 12 locations in 8 time zones, including DST zones and high latitudes', () => {
    expect(fixture.locations).toHaveLength(12);
    expect(new Set(PARITY_LOCATIONS.map((l) => l.timezone)).size).toBe(8);
    expect(PARITY_LOCATIONS.some((l) => l.id === 'oslo' && l.latitude > 59)).toBe(true);
    expect(PARITY_LOCATIONS.some((l) => l.id === 'tromso' && l.latitude > 69)).toBe(true);
    const tromso = fixture.locations.find((l) => l.id === 'tromso');
    expect(tromso?.highLatitudeRule).toBe('seventhofthenight');
    expect(fixture.locations.find((l) => l.id === 'hargeisa')?.highLatitudeRule).toBe('middleofthenight');
  });

  it('holds every day of 2026 for every location, with six prayers and two values each', () => {
    for (const loc of fixture.locations) {
      expect(loc.days, loc.id).toHaveLength(365);
      const unavailable = loc.days.filter((d) => d === null).length;
      expect(unavailable, `${loc.id} days the server could not compute`).toBe(0);
      for (const day of loc.days) expect(day).toHaveLength(PARITY_KEYS.length * 2);
    }
  });

  it('orders the prayers through the day for a mid-latitude location', () => {
    const hargeisa = fixture.locations.find((l) => l.id === 'hargeisa')!;
    for (const day of hargeisa.days) {
      const utc = PARITY_KEYS.map((_k, i) => day![i * 2]);
      expect([...utc].sort((a, b) => a - b)).toEqual(utc);
    }
  });

  it('shows the London clock jump on 2026-03-29 between the UTC and local values', () => {
    const london = fixture.locations.find((l) => l.id === 'london')!;
    const dhuhr = (dayIndex: number) => ({
      utc: london.days[dayIndex]![4],
      local: london.days[dayIndex]![5],
    });
    // 2026-03-28 is day index 86, 2026-03-30 is 88. Local time moves one hour ahead of UTC drift.
    const before = dhuhr(86);
    const after = dhuhr(88);
    const utcShift = after.utc - before.utc - 2 * 1440;
    expect(after.local - before.local - utcShift).toBe(60);
  });
});
