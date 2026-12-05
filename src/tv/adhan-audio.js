// Adhan audio for the TV display. Pure helpers (unit tested) plus a small player.
// The recordings live in public/tv/audio/ and are cached by the service worker, so playback
// needs no network. A missing or broken file never stops the display: the banner still shows.

export const ADHAN_SRC = {
  regular: '/tv/audio/adhan_regular.mp3',
  fajr: '/tv/audio/adhan_fajr.mp3',
};

// The recording starts only if the display notices the Adhan time within this many seconds.
// After a restart or a long freeze the moment has passed, and a late Adhan would confuse worshippers.
export const ADHAN_PLAY_WINDOW_SEC = 15;

export function adhanEventKey(date, prayerKey) {
  return date + ':' + prayerKey;
}

export function adhanSourceFor(prayerKey) {
  return prayerKey === 'fajr' ? ADHAN_SRC.fajr : ADHAN_SRC.regular;
}

/**
 * Audio settings: a choice made on this TV (?audio=off|on, remembered) wins over the mosque's
 * published setting (snapshot.audio). With neither, audio is on at full volume.
 */
export function audioSettings(snapshotAudio, localChoice) {
  const published = snapshotAudio && typeof snapshotAudio === 'object' ? snapshotAudio : {};
  let enabled = published.enabled !== false;
  if (localChoice === 'off') enabled = false;
  else if (localChoice === 'on') enabled = true;
  let volume = typeof published.volume === 'number' ? published.volume : 1;
  if (!(volume >= 0)) volume = 0;
  if (volume > 1) volume = 1;
  return { enabled, volume };
}

/**
 * Decides whether to start the Adhan now.
 * hit: { key, name } for the prayer whose Adhan time has passed; sinceSec: seconds since that time.
 */
export function shouldPlayAdhan({ hit, sinceSec, date, lastKey, enabled }) {
  if (!enabled || !hit) return false;
  // The Jumu'ah row shows the khutbah time, not an Adhan time, so no recording is started for it.
  if (hit.name === "Jumu'ah") return false;
  if (sinceSec < 0 || sinceSec >= ADHAN_PLAY_WINDOW_SEC) return false;
  return adhanEventKey(date, hit.key) !== lastKey;
}

/** Plays one recording at a time. Safe to call with no audio support or a missing file. */
export function createAdhanPlayer() {
  let el = null;
  function ensure() {
    if (el || typeof Audio === 'undefined') return el;
    try {
      el = new Audio();
      el.preload = 'auto';
    } catch (e) {
      el = null;
    }
    return el;
  }
  return {
    play(src, volume) {
      const a = ensure();
      if (!a) return false;
      try {
        a.pause();
        a.src = src;
        a.volume = volume;
        // Old engines return undefined from play(); newer ones reject when the file is missing
        // or the browser needs a tap first. Neither may break the display.
        const result = a.play();
        if (result && typeof result.catch === 'function') result.catch(function () {});
        return true;
      } catch (e) {
        return false;
      }
    },
    stop() {
      if (!el) return;
      try {
        el.pause();
      } catch (e) {
        /* nothing to stop */
      }
    },
  };
}
