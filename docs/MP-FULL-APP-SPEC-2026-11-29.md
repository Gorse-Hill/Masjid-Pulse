# Masjid Pulse — Full Mosque Application Specification
**Mirrored Architecture from CMZ (ConnectMazjid)**

**Document ID:** MP-FULL-APP-SPEC-2026-11-29  
**Version:** 1.2  
**Date:** 30 November 2026  
**Prepared By:** Masjid Pulse Engineering Team  
**Classification:** Product Specification — Future Expansion  
**Status:** Draft for Strategic Review — Mobile Fully Reintegrated  

---

## Executive Summary

This specification defines **Masjid Pulse Full Mosque Application** — a complete institutional operating system that mirrors the architecture and capabilities of CMZ (ConnectMazjid) while retaining Masjid Pulse’s core principles of offline reliability, zero cost for essential features, and extreme simplicity for volunteers.

The system expands beyond the certified Core Display System into a unified platform where a single Admin Portal update reaches:

- Android TV / Fire Stick displays  
- **Worshipper Mobile App (fully reintegrated — first-class surface)**  
- Website widgets  
- Google Business listing  
- Donation and event surfaces  

**Mobile reintegration principle:** The worshipper mobile app is no longer a deferred afterthought. It is a first-class surface that consumes the same DisplaySnapshot as the TV, with local salat alerts as a core capability. Phase 1 delivers the essential mobile experience immediately after Core reliability is proven; later phases add donations and events without changing the snapshot contract.

---

## 1. Product Vision

**Masjid Pulse Full** is the worshipper-facing and institutional operating system for mosques.

**Core promise (inherited from CMZ model):**  
Update once in the Admin Portal, and the change reaches everywhere — TV screens, mobile app, website widgets, and public listings — instantly.

**Retained Masjid Pulse principles:**
- Offline-first TV experience remains a first-class requirement.
- Core prayer display and pairing stay free forever.
- Non-technical volunteer setup remains under 5 minutes for the TV surface.

---

## 2. System Surfaces (Full Scope)

| Surface | Purpose | Status in Full Spec |
|---------|---------|---------------------|
| Web Admin Portal | Single source of truth for all mosque data | In Scope |
| Android TV Display App | Prayer times, Iqamah, Jummah, announcements, slides | In Scope (enhanced) |
| Worshipper Mobile App | Prayer times, salat alerts, Qibla, announcements, later donations/events | **Fully reintegrated (Phase 1 essential, Phase 2+ expanded)** |
| Public Website + Widgets | Embeddable prayer times, events, donation links | In Scope (new) |
| Donation System | Local mobile-money (Zaad/EVC/Sahal) with 0% platform fee | In Scope (new) |
| Events & Ticketing | Paid/free events with QR check-in | In Scope (new) |
| Google Listing Sync | Automatic update of prayer times on Google Business | In Scope (new) |
| MCP / AI Admin | Natural-language administration (optional) | Future |

---

## 3. Core Domain Model (Expanded)

In addition to the certified Core entities (Mosque, PrayerSchedule, Jummah, Announcement, Slide, Device, DisplaySnapshot, AuditLog), the Full Application adds:

- **Donation** (amount, type, recurring, gateway reference, campaign)
- **Event** (title, date, capacity, ticketing, QR check-in)
- **WorshipperProfile** (optional, for saved mosques and notification preferences)
- **WidgetConfiguration**
- **GoogleListingSync**
- **Role** expansion (multi-admin with granular permissions)

---

## 4. Key Functional Requirements (Mirrored from CMZ)

### 4.1 Admin Portal
- Single source of truth for prayer times, Iqamah, Jummah, announcements, events, donations, slides.
- Role-based access (Owner, Admin, Mu’adhin, Imam, Editor).
- One-edit synchronization to all surfaces.
- Display preview and publish workflow.
- Audit log of all critical changes.

### 4.2 Android TV App
- All Core modes retained (Prayer, Iqamah Countdown, Jummah, Announcement, Slideshow, Offline).
- Enhanced: full-screen countdowns, optional audio Athan (premium), screen blackout during Salah (premium).
- Code-based pairing (any Android TV, Fire Stick, or browser).
- Offline cache of latest DisplaySnapshot (mandatory).

### 4.3 Worshipper Mobile App
- Prayer dashboard with Adhan/Iqamah push notifications.
- Mosque finder (GPS).
- Events feed and announcements.
- Qibla compass.
- Donation portal (local mobile money: Zaad / EVC Plus / Sahal).
- Services hub (Nikkah, counseling — optional).
- Multi-language support.

### 4.4 Donations — Somaliland-First (Stripe Connect Removed)

**Stripe Connect is not available for Somaliland.**  
Somalia/Somaliland is not on Stripe’s supported countries list. A mosque based in Hargeisa cannot open a Stripe account or receive Stripe Connect payouts. Therefore Stripe Connect is removed from the recommended path.

**Recommended model for Somaliland mosques:**
- Integrate a local mobile-money gateway that supports **Zaad (Telesom)**, **EVC Plus**, and **Sahal**.
- Preferred gateways: WaafiPay, Sifalo Pay, or equivalent that aggregates these wallets.
- Funds settle directly to the mosque’s local wallet or bank account.
- **0% platform fee** on the Core tier. Mosque keeps 100% of the gift minus only the gateway’s processing fee.
- Donor flow: enter Zaad/EVC number → confirm on phone → automatic receipt.

**Optional international/diaspora path (not primary):**
- For donors outside Somaliland, a separate Stripe Checkout or merchant-of-record link may be offered, with manual or hawala-style settlement to the mosque. This is secondary and must not be presented as the default.

**Implementation notes:**
- Store only gateway transaction IDs and donor phone/email — never sensitive payment credentials.
- Webhooks or polling for payment confirmation.
- Automatic SMS/email receipt with amount, date, and mosque name.
- Campaign pages + QR codes that can be displayed on the TV surface (QR opens the mobile-money payment flow).

---

## 4.7 Worshipper Mobile App — Fully Reintegrated

**Goal:** The worshipper mobile app is a first-class surface. It consumes the same DisplaySnapshot the TV uses and provides reliable salat alerts. Phase 1 delivers the essential experience; Phase 2+ adds donations and events without changing the snapshot contract.

### Surfaces & Scope
| Feature | Phase 1 (Essential) | Phase 2+ |
|---------|---------------------|----------|
| Prayer times + Iqamah (from snapshot) | Yes | Yes |
| Salat alerts (Adhan/Iqamah) | Yes — on-device scheduling | Enhanced with optional server push |
| Mosque finder / saved mosque | Yes | Yes |
| Qibla compass | Yes | Yes |
| Announcements (read-only) | Yes | Yes |
| Offline mode | Yes — cache last snapshot | Yes |
| Donations | No | Yes (local mobile-money gateway) |
| Events / ticketing | No | Yes |
| Multi-language (Somali + EN + AR) | Yes | Yes |

### Recommended Architecture
**Framework:** Flutter (primary). Single codebase, strong offline (Hive/Drift), proven in Islamic companion apps.  
**Alternatives:** React Native or PWA-first.

**Data flow:**
1. User selects or is geolocated to a mosque that has published a DisplaySnapshot.
2. App fetches or uses cached snapshot.
3. Renders times, Iqamah rules, and announcements.
4. Schedules salat alerts on-device from the snapshot (works offline).
5. Background sync when online.

**Key modules:** `SnapshotClient`, `PrayerCalculator` (fallback), `NotificationScheduler`, `QiblaService`, `MosqueRepository`.

**Offline-first rules:** Last snapshot remains usable indefinitely. No blocking login required to view times.

**Backend impact (minimal):** Public read endpoint for DisplaySnapshot + optional mosque directory. No new write paths for Phase 1.

### Sample Flutter Structure
```
lib/
├── main.dart
├── core/theme, l10n (somali/en/ar), constants
├── data/models (DisplaySnapshot, Mosque), repositories, local cache
├── domain/prayer_calculator, notification_scheduler
├── features/home, mosque_finder, qibla, settings, alerts
└── services/snapshot_client, location_service
```

### 4.7.1 Interim — PWA Salat Alerts (Before Full Flutter App)

**Purpose:** Deliver phone-based Adhan/Iqamah alerts quickly using the existing web stack, without waiting for the full Flutter app.

**Scope (interim only):**
- Public PWA page (e.g. `/alerts` or `/mosque/:slug`).
- Fetches the same DisplaySnapshot the TV uses.
- Requests notification permission.
- Schedules local notifications for Adhan and Iqamah (next 24–48 hours).
- Reschedules when a new snapshot is published.
- “Add to Home Screen” prompt for better reliability.

**How it works:**
1. User opens the PWA and selects the mosque.
2. PWA fetches the latest snapshot.
3. Service Worker + Notification API schedule local alerts.
4. Phone fires the notification even if the browser is in the background (best on Android Chrome; iOS requires home-screen install).
5. On next open or background sync, the PWA refreshes and reschedules.

**Limitations:**
- iOS Safari has stricter background limits than Android.
- Requires user permission and (on iOS) installation to the home screen.
- No server push required for the basic version.

**Relationship to Flutter:**
- This PWA is an interim bridge so worshippers can receive alerts immediately.
- The full Flutter app (Phase 1) remains the long-term worshipper surface and will reuse the same snapshot contract and alert logic.
- Once the Flutter app is stable, the PWA alerts page can be retired or kept as a zero-install fallback.

### 4.7.2 Flutter Setup Steps (Phase 1 — iOS First)

**Goal:** Create a Flutter project that can receive salat alerts natively on iOS (and later Android), consuming the same DisplaySnapshot as the TV.

**Prerequisites**
- Flutter SDK installed (`flutter doctor` passes).
- Xcode installed (for iOS).
- Apple Developer account (for device testing / TestFlight).

**Steps**

1. **Create the project**
   ```bash
   flutter create masjid_pulse_mobile
   cd masjid_pulse_mobile
   ```

2. **Add core dependencies** (`pubspec.yaml`)
   ```yaml
   dependencies:
     flutter:
       sdk: flutter
     http: ^1.2.0
     flutter_local_notifications: ^17.0.0
     timezone: ^0.9.0
     hive: ^2.2.3
     hive_flutter: ^1.1.0
     geolocator: ^12.0.0
     flutter_qiblah: ^2.2.0
   ```

3. **Recommended folder structure**
   ```
   lib/
   ├── main.dart
   ├── app.dart
   ├── core/theme, l10n, constants
   ├── data/models/display_snapshot.dart
   ├── data/local/snapshot_cache.dart
   ├── domain/notification_scheduler.dart
   ├── features/home, alerts, qibla, settings
   └── services/snapshot_client.dart
   ```

4. **Snapshot client (example)**
   ```dart
   // services/snapshot_client.dart
   Future<DisplaySnapshot> fetchSnapshot(String slug) async {
     final res = await http.get(Uri.parse('https://your-api/snapshot/$slug'));
     return DisplaySnapshot.fromJson(jsonDecode(res.body));
   }
   ```

5. **On-device notification scheduling**
   - Use `flutter_local_notifications` + `timezone`.
   - On app start or snapshot update, schedule Adhan and Iqamah for the next 24–48 hours.
   - Works offline once scheduled.

6. **iOS setup**
   - Open `ios/Runner.xcworkspace` in Xcode.
   - Enable Push Notifications capability (even for local notifications).
   - Add notification permission request on first launch.
   - Run on a physical iPhone:
     ```bash
     flutter run
     ```

7. **Minimum Phase 1 features**
   - Select mosque by slug or QR.
   - Show today’s times from snapshot.
   - Enable/disable salat alerts.
   - Offline cache of last snapshot.
   - Qibla compass (optional in first build).

**Relationship to PWA**
- Flutter is the reliable long-term path for phone alerts.
- The PWA remains a zero-install fallback when served over HTTPS.
- Both consume the same DisplaySnapshot contract.

### Success Criteria
- Same times as TV within 60 s when online.
- Usable after 24 h airplane mode.
- New user setup < 2 minutes (select mosque → see times → enable salat alerts).

---

### 4.5 Events
- Create free or paid events.
- QR code check-in.
- Notifications to worshippers.

### 4.6 Website Widgets
- Embeddable prayer time widget.
- Events widget.
- Donation widget.

---

## 5. Technical Architecture (Recommended)

| Layer | Recommendation |
|-------|----------------|
| Backend | GraphQL API (or REST equivalent) |
| Database | PostgreSQL |
| Admin Portal | Next.js / React (responsive) |
| Mobile App | Flutter or React Native (or PWA first) |
| TV App | Native Kotlin (Android TV) with Room local cache |
| Payments | Local mobile-money gateway (Zaad / EVC Plus / Sahal via WaafiPay or equivalent). Stripe Connect removed for Somaliland. |
| Sync | DisplaySnapshot pattern retained for TV reliability |
| Hosting | Managed cloud (Vercel + managed Postgres) |

---

## 6. Business Model (Proposed)

| Tier | Price | Includes |
|------|-------|----------|
| Core | Free forever | Prayer times on TV/app/web, unlimited screens, single admin, announcements, basic events, local mobile-money donations (0% platform fee) |
| Essentials | $7.99–$9.99/mo | Full-screen countdowns, prayer change reminders, Jummah highlighting |
| Prayer+ | $9.99–$11.99/mo | Audio Athan, Salah blackout, Iqamah-only mode |
| Community | $29.99/mo | All features + multi-admin |

*Note: Exact pricing to be validated against CMZ and local market. Core remains free.*

---

## 7. Implementation Phasing

| Phase | Scope | Prerequisite |
|-------|-------|--------------|
| Phase 0 | Certified Core Display System | Already defined |
| Phase 1 | Worshipper Mobile App (read-only prayer times + local notifications + Qibla + offline snapshot) — see §4.7 | Core proven in real mosques |
| Phase 2 | Donations (local mobile-money gateway: Zaad/EVC/Sahal, 0% platform fee) + Events | Phase 1 stable |
| Phase 3 | Widgets + Google Listing Sync | Phase 2 stable |
| Phase 4 | Multi-admin + Premium display features | Demand validated |

---

## 8. Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Feature bloat before Core is proven | Strict phasing; Core remains independently certifiable |
| Competition with mature CMZ | Differentiate on offline reliability and Somaliland/Horn of Africa focus |
| Payment compliance | Use licensed local mobile-money gateway; no custom payment processing |
| Support load | Self-service first; community support channel |

---

## 10. CMZ Reference Summary (November 2026)

The Full Spec is intentionally aligned with the current CMZ platform:

- **Developer:** MSA Software LLC (McKinney, Texas)
- **Scale:** 800+ masjids (US, Canada, UK, Australia)
- **Architecture:** Centralized Admin Portal → Mobile App + Masjid TV + Web Widgets + Google listing
- **API:** GraphQL
- **AI:** MCP server (@cmzapp/cmz-mcp)
- **TV:** Hardware-free (Android TV, Fire Stick, browser), code pairing, 9 languages
- **Payments:** Local mobile-money gateway (Zaad/EVC/Sahal). Stripe Connect not available for Somaliland.
- **Free tier:** Genuinely usable (unlimited TVs, widgets, single admin, donations, events)
- **Premium:** $7.99–$29.99/mo (audio Athan, multi-admin, advanced displays)
- **Mobile app (iOS):** CMZ (ConnectMazjid) – Events — App Store ID 6446208222, 4.9/5 (56 ratings), free. Latest version 4.26.0 (Nov 2026). Confirmed features: prayer times + Adhan/Iqamah alerts, Qibla, masjid finder, events, Zakat/Sadaqah donations, Hijri calendar. Recent notes: GraphQL timeout fixes, DST handling, removed “Switch to Admin” on iOS.

Masjid Pulse Full retains the same “update once, sync everywhere” promise while adding offline-first reliability and Somali-language support as differentiators for the Horn of Africa.

---

**Document ID:** MP-FULL-APP-SPEC-2026-11-29  
**Classification:** Product Specification — Future Expansion  
**One mosque. One screen. One week. Then expand.**
