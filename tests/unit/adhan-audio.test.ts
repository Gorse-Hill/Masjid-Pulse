import { describe, expect, it } from 'vitest';
// @ts-expect-error plain JS module shared with the TV bundle
import * as A from '../../src/tv/adhan-audio.js';

describe('adhan audio decisions', () => {
  const hit = { key: 'dhuhr', name: 'Dhuhr' };
  const base = { hit, sinceSec: 2, date: '2026-12-04', lastKey: '', enabled: true };

  it('plays once when the Adhan time has just arrived', () => {
    expect(A.shouldPlayAdhan(base)).toBe(true);
  });
  it('does not repeat the same event', () => {
    expect(A.shouldPlayAdhan({ ...base, lastKey: '2026-12-04:dhuhr' })).toBe(false);
  });
  it('plays the same prayer again the next day', () => {
    expect(A.shouldPlayAdhan({ ...base, date: '2026-12-05', lastKey: '2026-12-04:dhuhr' })).toBe(true);
  });
  it('skips an Adhan noticed late, for example after a restart', () => {
    expect(A.shouldPlayAdhan({ ...base, sinceSec: A.ADHAN_PLAY_WINDOW_SEC })).toBe(false);
    expect(A.shouldPlayAdhan({ ...base, sinceSec: 40 })).toBe(false);
  });
  it('stays silent when audio is off or there is no Adhan', () => {
    expect(A.shouldPlayAdhan({ ...base, enabled: false })).toBe(false);
    expect(A.shouldPlayAdhan({ ...base, hit: null })).toBe(false);
  });
  it('stays silent for the Jumuah khutbah row', () => {
    expect(A.shouldPlayAdhan({ ...base, hit: { key: 'dhuhr', name: "Jumu'ah" } })).toBe(false);
  });
  it('picks the Fajr recording for Fajr and the regular one otherwise', () => {
    expect(A.adhanSourceFor('fajr')).toBe('/tv/audio/adhan_fajr.mp3');
    for (const k of ['dhuhr', 'asr', 'maghrib', 'isha']) 
      expect(A.adhanSourceFor(k)).toBe('/tv/audio/adhan_regular.mp3');
  });
});

describe('audio settings', () => {
  it('is on at full volume by default', () => {
    expect(A.audioSettings(undefined, null)).toEqual({ enabled: true, volume: 1 });
  });
  it('uses the published setting and clamps the volume', () => {
    expect(A.audioSettings({ enabled: false, volume: 0.4 }, null)).toEqual({ enabled: false, volume: 0.4 });
    expect(A.audioSettings({ volume: 5 }, null).volume).toBe(1);
    expect(A.audioSettings({ volume: -1 }, null).volume).toBe(0);
  });
  it('lets a choice made on this TV win', () => {
    expect(A.audioSettings({ enabled: true }, 'off').enabled).toBe(false);
    expect(A.audioSettings({ enabled: false }, 'on').enabled).toBe(true);
  });
});
