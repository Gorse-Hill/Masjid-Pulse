# Masjid Pulse — Full Mosque Application Specification
**Mirrored Architecture from CMZ (ConnectMazjid)**

**Document ID:** MP-FULL-APP-SPEC-2026-11-29  
**Version:** 1.0-Draft  
**Date:** 29 November 2026  
**Prepared By:** Masjid Pulse Engineering Team  
**Classification:** Product Specification — Future Expansion  
**Status:** Draft for Strategic Review  

---

## Executive Summary

This specification defines **Masjid Pulse Full Mosque Application** — a complete institutional operating system that mirrors the architecture and capabilities of CMZ (ConnectMazjid) while retaining Masjid Pulse’s core principles of offline reliability, zero cost for essential features, and extreme simplicity for volunteers.

The system expands beyond the certified Core Display System into a unified platform where a single Admin Portal update reaches:

- Android TV / Fire Stick displays  
- Worshipper mobile app  
- Website widgets  
- Google Business listing  
- Donation and event surfaces  

**Important:** This is a **future expansion specification**. It is not part of the certified v1.0 Core product. Implementation should only begin after the Core Display System has proven reliability in real mosques.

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
| Worshipper Mobile App | Prayer reminders, events, donations, Qibla, announcements | In Scope (new) |
| Public Website + Widgets | Embeddable prayer times, events, donation links | In Scope (new) |
| Donation System | Stripe-powered Zakat/Sadaqah with 0% platform fee | In Scope (new) |
| Events & Ticketing | Paid/free events with QR check-in | In Scope (new) |
| Google Listing Sync | Automatic update of prayer times on Google Business | In Scope (new) |
| MCP / AI Admin | Natural-language administration (optional) | Future |

---

## 3. Core Domain Model (Expanded)

In addition to the certified Core entities (Mosque, PrayerSchedule, Jummah, Announcement, Slide, Device, DisplaySnapshot, AuditLog), the Full Application adds:

- **Donation** (amount, type, recurring, Stripe reference, campaign)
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
- Donation portal (Stripe).
- Services hub (Nikkah, counseling — optional).
- Multi-language support.

### 4.4 Donations
- Stripe integration with 0% platform fee (mosque keeps 100% minus Stripe fees).
- One-time and recurring donations.
- Campaign pages and QR codes for TV/display.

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
| Payments | Stripe |
| Sync | DisplaySnapshot pattern retained for TV reliability |
| Hosting | Managed cloud (Vercel + managed Postgres) |

---

## 6. Business Model (Proposed)

| Tier | Price | Includes |
|------|-------|----------|
| Core | Free forever | Prayer times on TV/app/web, unlimited screens, single admin, announcements, basic events, Stripe donations (0% platform fee) |
| Essentials | $7.99–$9.99/mo | Full-screen countdowns, prayer change reminders, Jummah highlighting |
| Prayer+ | $9.99–$11.99/mo | Audio Athan, Salah blackout, Iqamah-only mode |
| Community | $29.99/mo | All features + multi-admin |

*Note: Exact pricing to be validated against CMZ and local market. Core remains free.*

---

## 7. Implementation Phasing

| Phase | Scope | Prerequisite |
|-------|-------|--------------|
| Phase 0 | Certified Core Display System | Already defined |
| Phase 1 | Worshipper Mobile App (read-only prayer times + notifications) | Core proven in 10+ mosques |
| Phase 2 | Donations + Events | Phase 1 stable |
| Phase 3 | Widgets + Google Listing Sync | Phase 2 stable |
| Phase 4 | Multi-admin + Premium display features | Demand validated |

---

## 8. Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Feature bloat before Core is proven | Strict phasing; Core remains independently certifiable |
| Competition with mature CMZ | Differentiate on offline reliability and Somaliland/Horn of Africa focus |
| Payment compliance | Use Stripe only; no custom payment processing |
| Support load | Self-service first; community support channel |

---

## 9. Decision Request

Approve this Full Mosque Application Specification as the **strategic roadmap** for Masjid Pulse beyond the certified Core Display System.

**Next step:**  
After Core pilot success, initiate Phase 1 (Worshipper Mobile App) as a separate project with its own architecture and implementation certification.

---

**Document ID:** MP-FULL-APP-SPEC-2026-11-29  
**Classification:** Product Specification — Future Expansion  
**One mosque. One screen. One week. Then expand.**
