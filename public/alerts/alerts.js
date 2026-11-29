// Masjid Pulse — PWA Salat Alerts Client
// File: public/alerts.js
// Schedules local Adhan/Iqamah notifications from DisplaySnapshot

let scheduledTimers = [];

async function enableSalatAlerts(mosqueSlug) {
  if (!('Notification' in window) || !('serviceWorker' in navigator)) {
    alert('Notifications are not supported on this device.');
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
