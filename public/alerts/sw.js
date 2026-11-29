// Masjid Pulse — PWA Salat Alerts (Interim)
// File: public/sw.js
// Service Worker for local Adhan/Iqamah notifications

const CACHE_NAME = 'masjid-pulse-alerts-v1';

self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(clients.claim());
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    clients.openWindow('/alerts')
  );
});

// Handle scheduled notifications
self.addEventListener('message', (event) => {
  if (event.data && event.data.type === 'SCHEDULE_ALERT') {
    const { title, body, time } = event.data;
    scheduleNotification(title, body, time);
  }
});

function scheduleNotification(title, body, time) {
  const delay = time - Date.now();
  if (delay > 0) {
    setTimeout(() => {
      self.registration.showNotification(title, {
        body,
        icon: '/icon-192.png',
        badge: '/icon-192.png',
        tag: title,
        requireInteraction: false,
        silent: false
      });
    }, delay);
  }
}
