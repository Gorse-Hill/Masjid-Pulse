// Masjid Pulse — PWA Salat Alerts Client
// File: public/alerts.js
// Schedules local Adhan/Iqamah notifications from DisplaySnapshot

let scheduledTimers = [];

window.enableSalatAlerts = async function enableSalatAlerts(mosqueSlug) {
  if (!('Notification' in window) || !('serviceWorker' in navigator)) {
    showLimitationMessage();
    return;
  }

  const permission = await Notification.requestPermission();
  if (permission !== 'granted') {
    alert('Please allow notifications to receive salat alerts.');
    return;
  }

  const registration = await navigator.serviceWorker.register('/sw.js');
  await navigator.serviceWorker.ready;

  // Fetch latest snapshot
  const res = await fetch(`/api/snapshot/${mosqueSlug}`);
  const snapshot = await res.json();

  clearScheduledAlerts();
  scheduleAlertsFromSnapshot(snapshot, registration);

  localStorage.setItem('alertsEnabled', 'true');
  localStorage.setItem('mosqueSlug', mosqueSlug);
  alert('Salat alerts enabled. You will be notified for Adhan and Iqamah.');
}

function showLimitationMessage() {
  const isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent);
  const msg = document.createElement('div');
  msg.style.cssText = 'position:fixed;bottom:20px;left:20px;right:20px;background:#1e293b;color:#fff;padding:20px;border-radius:12px;font-size:15px;z-index:9999;';

  if (isIOS) {
    msg.innerHTML = `
      <strong>iOS Limitation</strong><br><br>
      Notifications are not available in regular Safari over HTTP.<br><br>
      <strong>To receive alerts on iPhone:</strong><br>
      1. Tap the Share button (square with arrow) at the bottom of Safari.<br>
      2. Tap <em>Add to Home Screen</em>.<br>
      3. Open the app from your Home Screen.<br>
      4. For full reliability, the page must also be served over HTTPS.<br><br>
      <button onclick="this.parentElement.remove()" style="background:#22c55e;color:#000;border:none;padding:10px 16px;border-radius:8px;margin-top:8px;">Close</button>
    `;
  } else {
    msg.innerHTML = `
      <strong>Android: Notifications Blocked</strong><br><br>
      This browser is not allowing notifications.<br><br>
      <strong>Try this:</strong><br>
      1. Use Google Chrome (not another browser).<br>
      2. Tap the three-dot menu → Settings → Site settings → Notifications.<br>
      3. Make sure notifications are allowed for this site.<br>
      4. Close this tab and reopen the page.<br><br>
      <button onclick="this.parentElement.remove()" style="background:#22c55e;color:#000;border:none;padding:10px 16px;border-radius:8px;margin-top:8px;">Close</button>
    `;
  }
  document.body.appendChild(msg);
}

function scheduleAlertsFromSnapshot(snapshot, registration) {
  const now = Date.now();
  const prayers = snapshot.prayers || []; // expected: [{ name, adhan, iqamah }]

  prayers.forEach((prayer) => {
    const adhanTime = new Date(prayer.adhan).getTime();
    const iqamahTime = prayer.iqamah ? new Date(prayer.iqamah).getTime() : null;

    if (adhanTime > now) {
      const delay = adhanTime - now;
      const timer = setTimeout(() => {
        registration.showNotification(`${prayer.name} Adhan`, {
          body: `It is time for ${prayer.name} at ${snapshot.mosqueName}`,
          icon: '/icon-192.png',
          tag: `${prayer.name}-adhan`
        });
      }, delay);
      scheduledTimers.push(timer);
    }

    if (iqamahTime && iqamahTime > now) {
      const delay = iqamahTime - now;
      const timer = setTimeout(() => {
        registration.showNotification(`${prayer.name} Iqamah`, {
          body: `Iqamah for ${prayer.name} is now`,
          icon: '/icon-192.png',
          tag: `${prayer.name}-iqamah`
        });
      }, delay);
      scheduledTimers.push(timer);
    }
  });
}

function clearScheduledAlerts() {
  scheduledTimers.forEach(clearTimeout);
  scheduledTimers = [];
}

// Auto-refresh every 15 minutes if alerts are enabled
setInterval(async () => {
  if (localStorage.getItem('alertsEnabled') === 'true') {
    const slug = localStorage.getItem('mosqueSlug');
    if (slug) {
      const registration = await navigator.serviceWorker.ready;
      const res = await fetch(`/api/snapshot/${slug}`);
      const snapshot = await res.json();
      clearScheduledAlerts();
      scheduleAlertsFromSnapshot(snapshot, registration);
    }
  }
}, 15 * 60 * 1000);
