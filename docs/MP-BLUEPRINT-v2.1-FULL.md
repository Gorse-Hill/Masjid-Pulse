# Masjid Pulse v2.1 Developer Blueprint: CMZ Mirror
**Fully Updated Revision — Somaliland-First & Phase 1 Aligned**

**Document ID:** MP-BLUEPRINT-v2.1-FULL  
**Version:** 2.1-rev (30 November 2026)  
**Prepared By:** Ahmed Gorse, AG Strategic Advisory  
**Status:** Master document incorporating all amendments, Somaliland payments decision, Phase 1 clarifications, and the public snapshot endpoint

---

## Change Log (this revision)

- **Payments:** Stripe Connect adapter removed. Single mobile-money path for Somaliland (preferred gateway: Sifalo Pay). Wallets: ZAAD, e-Dahab, EVC Plus, Sahal (plus Premier Wallet and cards per Sifalo listing). Refund coverage verified per wallet before Phase 3.
- **Optional diaspora path:** A separate, manually settled Stripe Checkout link may be offered for non-Somaliland donors only. Not the default.
- **PWA:** Worshipper alerts PWA is an interim test surface only (outside formal Phase 1). Formal worshipper surface is Flutter.
- **Phase 1 Athan gate:** Airplane-mode test uses the Flutter on-device scheduler only. PWA / web-push does not count.
- **Public snapshot route:** `GET /api/public/mosques/:id/snapshot` added (no auth, CORS, 60 s cache, rate-limited). Returns published snapshot payload (version, publishedAt, paused, mosque, days, jummah, announcements). Slides, donation details and source remain private.
- **Flutter client:** Updated to call the public route; base URL from `--dart-define=MP_API_BASE_URL`. Mosque identifier is ID until slug is added.
- **Free plan:** Aligned with CMZ — unlimited TV screens, themes and shipped languages on Core.
- **Schema:** 37 tables as defined (23 new + 4 changed).
- **Test pack:** 12 Phase 1 cases from CMZ release history attached as acceptance gate.

---

## 1. Purpose, scope and mirror principle

Masjid Pulse v2 takes the verified TV display core and grows it into a full mosque companion that matches the CMZ (ConnectMazjid) feature set: a worshipper app, an admin portal, mosque TV, a public masjid page, website widgets, events with ticketing, giving and services.

**Mirror principle.** The build copies what CMZ does, not how it looks. Names, screens, copy, icons, code and brand identity are Masjid Pulse’s own. The logo, green and red palette and the TV-with-heartbeat mark stay as supplied.

**One publish, every channel.** An admin changes a prayer time, announcement or event once. The mobile app, TV screens, public page, website widgets and notifications all read the same published snapshot.

**What exists today** (commit lineage through 8418d69): Express 5 + TypeScript API, SQLite (better-sqlite3), 14 tables, JWT auth, zod, rate limiting, nodemailer, Admin SPA + mobile admin PWA, TV web display + Kotlin WebView shell (leanback, boot start, offline cache), adhan-js shared by server and TV, iqamah rules, Jumu’ah, announcements, slides, emergency pause, audit log, device pairing.

**Scope change record.** CORE-v2 listed the public worshipper app, donations, events and services as outside the core certification. This blueprint is the input for the new architecture certification. Each phase closes with its own evidence run.

---

## 2. Product phases

| Phase | Outcome | Surfaces touched |
|-------|---------|------------------|
| 0 | Core green: CI run, TV hardware test, Node 22 | API, TV |
| 1 | Worshipper app with mosque finder, Salah, Athan alerts, Qibla, announcements | Mobile (Flutter), API |
| 2 | Events, RSVP, Hijri calendar, Jumu’ah khatib, feed, Hadith, Iqamah widget | Mobile, admin, TV, API |
| 3 | Giving, services, ticketing with QR check-in | Mobile, admin, web, API |
| 4 | Public masjid page, web widgets, multi-screen TV themes, languages, plans | Web, TV, admin |
| 5 | Home Islamic TV mode, Google listing sync, analytics | TV, web |

---

## 3. Architecture and technology

One API and one published snapshot per mosque feed five clients: worshipper app (Flutter), admin portal, TV displays, public page, website widgets.

| Area | Decision | Reason |
|------|----------|--------|
| Mobile app | Flutter, one codebase for Android and iOS, RTL ready | One team ships both stores |
| Backend | Keep Express 5 + TypeScript; modules under `src/modules/` | Core already tested |
| Database | SQLite WAL for Phases 1–2; PostgreSQL before Phase 3 payments | Row locking needed for payments |
| Geo search | Bounding box + haversine on SQLite; PostGIS later | Simple for thousands of mosques |
| File storage | Local disk now; S3-compatible before Phase 2 | Event/slide images grow |
| Prayer maths | adhan-js (server + TV); adhan-dart (mobile); same reference cases | Identical results |
| Push | Firebase Cloud Messaging | One sender, topic per mosque |
| Athan alerts | Scheduled on-device from locally computed times | Fires with no internet |
| Payments | Provider interface; **Somaliland: mobile-money only** (Sifalo Pay preferred) | Stripe Connect not available in Somaliland |
| Public page | Server-rendered HTML at `/m/{slug}` | Search engines + Google listing |
| Languages | ICU message files; English, Arabic, Somali first | Pilot audience; RTL from day one |
| Toolchain | Node 22.18, JDK 17, Gradle 8.7, AGP 8.5.2 | Matches CI |

**Request path.** Admin writes → API validates & stores → on publish builds versioned snapshot. TVs poll every 30 s. Mobile reads snapshot on open and on push. Notifications queue in outbox; worker sends via FCM.

**Public snapshot endpoint (implemented).**  
`GET /api/public/mosques/:id/snapshot`  
- No authentication, CORS allowed, `Cache-Control: public, max-age=60`.  
- Supports `?version=N` → `{ unchanged: true }`.  
- Rate limit 60 req/min per client.  
- 404 if mosque unknown or never published; 400 on bad id.  
- Respects pause state; rolls days forward the same way the TV poll does.  
- Payload: version, publishedAt, paused, mosque, days, jummah, announcements.  
- Slides, donation details and source remain private.

---

## 4. Roles and permissions

Eight actors. Every check runs on the server; every mosque-scoped query filters by `mosque_id`.

| Role | Scope | Can do |
|------|-------|--------|
| Guest | Public | Browse directory, public page, times, events, Qibla |
| Worshipper | Own account | Follow mosques, set alerts, RSVP, buy tickets, donate, request services |
| Editor | One mosque | Prayer times, announcements, slides, events, Jumu’ah, services content |
| Admin | One mosque | Everything editor + devices, giving campaigns, ticket tiers, users below owner |
| Owner | One mosque | Everything admin + plan, payout account, ownership transfer |
| Door staff | One event | Scan tickets and see check-in list for assigned events |
| Platform admin | All mosques | Verify mosques, handle directory reports, view platform health (no donor details) |
| Device | One mosque | Read published snapshot with hashed device token |

**Publish rule:** Editors save drafts; Admin or Owner publishes. Keeps TV on approved content only.

---

## 5. Data model

v2.1 adds 23 tables and changes 4 existing ones → 37 tables total. Each ships as a numbered migration with rollback and tests.

**Key new tables:** mosque_profiles (slug, lat/lng, social_links, verified_at), follows, push_installs, alert_preferences, events, ticket_tiers, registrations, tickets, campaigns, donations (PII), services, special_days, leadership_members, notification_outbox, etc.

**Changed tables:** jummah_schedules (+ khatib_name, topic, replaces_dhuhr), devices (+ screen_name, theme, orientation, language, feature_flags, last_seen_at), announcements (+ category, pinned, push), prayer settings (+ sunrise_offset_min, high_latitude_rule, per-prayer minute adjustment, prohibited windows).

Conventions: money as integer minor units + ISO currency; timestamps UTC ISO; soft delete for public content; append-only audit_logs; PII only in marked tables.

---

## 6. API specification (excerpt)

Public routes need no token. Account routes take worshipper JWT. Mosque routes take staff JWT + role check. TV routes take device token.

Relevant public endpoints already defined or implemented:
- `GET /api/public/mosques/:id/snapshot` (implemented)
- `GET /mosques/{id}/times?from&to` (published days)
- `GET /times/calculate?lat&lng&method&madhab&date` (device location)
- `GET /mosques?lat&lng&radius_km&q` (directory)
- `GET /mosques/{slug}` (profile)

Snapshot v2 adds events (next 14 days), special days, giving progress, screen settings. Version still increments once per publish.

---

## 7. Worshipper mobile app (Flutter)

Opens on Home with next-prayer countdown; works offline after first sync. Five bottom tabs: Home, Salah, Masjids, Events, More.

**Key flows**
1. Find and follow → Salah tab shows that mosque’s times.
2. **Athan alert:** Device schedules from stored times (7 days ahead Android, 5 days iOS). Daily background task + every app open refresh the schedule. Airplane-mode test requires this Flutter scheduler.
3. RSVP / ticket buy.
4. Give (mobile-money checkout).

**Offline rules:** Store last snapshot, next 30 days of calculated times, tickets, followed mosques.

**Quality targets:** Cold start to Home < 2 s on mid-range Android; crash-free sessions > 99.5 % in pilot; text readable at 200 % scale; screen-reader labels on every control.

**Interim note:** The worshipper alerts PWA is a temporary test surface for web-push validation only. It sits outside Phase 1 scope and does not replace the Flutter app.

---

## 10. Notifications and Athan engine

Prayer alerts are scheduled on the phone from locally stored times (no internet required). Server push carries everything else.

**Parity test:** 12 reference locations across 8 time zones (including DST days and high-latitude Oslo/Tromso). adhan-js (server + TV) and adhan-dart (mobile) must match to the minute for every day of a year. Runs in CI on every prayer-code change.

**Phase 1 airplane-mode gate:** Athan must fire on 3 Android + 2 iOS phones in airplane mode. Only the Flutter on-device scheduler satisfies this.

---

## 11. Giving, services and ticketing — Somaliland-First

Money moves straight from the donor to the mosque’s own payment account. Masjid Pulse never holds funds.

**Payment provider interface**

Phase 3 ships one adapter. The adapter is built against Sifalo Pay. Its own plugin listing names ZAAD, e-Dahab, EVC Plus, Sahal and Premier Wallet, plus Mastercard and Visa. Pending wallet approvals stay pending instead of failing, so the donation record carries a pending state. WaafiPay stays as a second candidate. The listing found for it does not name e-Dahab.

**Refund coverage.** Sifalo’s documentation shows full refunds for ZAAD only. It names no refund route for e-Dahab, EVC Plus, Sahal or cards. The Phase 3 gateway test measures a refund on each of the four wallets and on a card. Until that run is done, the ticketing refund rules use the ZAAD full-refund path and treat the other wallets as manual refunds through the mosque’s own account.

- **Optional diaspora path:** Separate Stripe Checkout (or merchant-of-record) link for donors outside Somaliland, with manual settlement. Not the default for Somaliland mosques.
- Platform fee on Core tier: owner decision (blueprint does not set 0 %).
- Donor data: gateway transaction ID + phone/email; full donor name optional and supports anonymous.

---

## Phase 1 Acceptance Gate

- [ ] Parity test passes for 12 locations across 8 time zones, every day of a year  
- [ ] Athan fires on 3 Android and 2 iOS phones in airplane mode (Flutter on-device scheduler only)  
- [ ] Finder returns a mosque within 5 km in under 1 second  
- [ ] Closed beta of 20 users for 2 weeks, crash-free sessions above 99.5 percent  
- [ ] The 12 Phase 1 cases from the CMZ test pack (see companion checklist)

---

## Companion documents

- `PHASE-1-TEST-CASES-CHECKLIST.md` — 12 Phase 1 cases extracted from CMZ release history  
- Full Spec (updated for Somaliland mobile-money)  
- CI workflow (`.github/workflows/ci.yml`) includes Node tests + Android TV emulator; Flutter job ready for hosted runners

**Document status:** Fully updated master blueprint.  
**Next implementation step:** Public snapshot route is written; Flutter client updated; first real verification runs on GitHub CI.
