// Starts the Adhan recording on the TV display. It reads the same cached snapshot the display
// renders (localStorage), so it needs no change to tv.js and works offline.
import * as D from '../shared/tv-entry.ts';
import {
  adhanEventKey,
  adhanSourceFor,
  audioSettings,
  createAdhanPlayer,
  shouldPlayAdhan,
} from './adhan-audio.js';

const KEY_SNAPSHOT = 'mp_tv_snapshot';
const KEY_AUDIO = 'mp_tv_audio'; // 'on' | 'off': a choice made on this TV with ?audio=off or ?audio=on
const KEY_PLAYED = 'mp_tv_adhan_played';
const API_KEY = 'mp_tv_api';

function read(key) {
  try {
    return JSON.parse(localStorage.getItem(key));
  } catch {
    return null;
  }
}
function write(key, value) {
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch {
    /* storage unavailable: the in-memory key below still prevents a repeat */
  }
}

const choice = new URLSearchParams(location.search).get('audio');
const preview = new URLSearchParams(location.search).get('preview') === '1';
if (choice === 'on' || choice === 'off') write(KEY_AUDIO, choice);

const apiFromQuery = new URLSearchParams(location.search).get('api');
const API = String(apiFromQuery || read(API_KEY) || '').replace(/\/+$/, '');
const mediaUrl = (url) => (url && url.charAt(0) === '/' ? API + url : url);

const player = createAdhanPlayer();

// Preview mode (admin Test Adhan button): play once immediately.
if (preview) {
  const settings = audioSettings(null, 'on');
  player.play(mediaUrl(adhanSourceFor('fajr')), settings.volume);
}

let lastKey = read(KEY_PLAYED) || '';

function dueAdhan(snapshot, now) {
  const days = D.snapshotDaysFor(snapshot, D.datesAround(now.date, 1, 1));
  for (let i = 0; i < days.length; i++) {
    const d = days[i];
    const base = (Date.parse(d.date + 'T00:00:00Z') - Date.parse(now.date + 'T00:00:00Z')) / 1000;
    const prayers = D.displayPrayersForDay(d, snapshot.jummah);
    for (let j = 0; j < prayers.length; j++) {
      const p = prayers[j];
      const since = now.seconds - (base + D.adhanAbsMinutes(p) * 60);
      if (since >= 0 && since < 60) return { key: p.key, name: p.name, sinceSec: since };
    }
  }
  return null;
}

function check() {
  const snapshot = read(KEY_SNAPSHOT);
  if (!snapshot || !snapshot.mosque) return;
  const now = D.localNow(snapshot.mosque.timezone);
  const hit = dueAdhan(snapshot, now);
  const settings = audioSettings(snapshot.audio, read(KEY_AUDIO));
  if (
    !shouldPlayAdhan({
      hit: hit,
      sinceSec: hit ? hit.sinceSec : -1,
      date: now.date,
      lastKey: lastKey,
      enabled: settings.enabled,
    })
  )
    return;
  // Remember the event before starting, so a restart in the same minute cannot repeat it.
  lastKey = adhanEventKey(now.date, hit.key);
  write(KEY_PLAYED, lastKey);
  player.play(mediaUrl(adhanSourceFor(hit.key)), settings.volume);
}

setInterval(check, 2000);
