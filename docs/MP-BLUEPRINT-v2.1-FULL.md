# Masjid Pulse v2.1 Developer Blueprint: CMZ Mirror

Prepared by Ahmed Gorse, AG Strategic Advisory · Nov 21, 2026

**Version 2.1, 30 November 2026.** Adds nine amendments from the CMZ comparison: free plan shape, leadership and social links, calculation controls, Ramadan schedule kinds, screen status, prohibited prayer times, Iqamah widget, notification behaviour and an optional live khutbah slide. The schema moves to 37 tables. The test pack of 17 cases from CMZ's release history joins the Phase 1 to Phase 3 gates ([companion document](https://claude.ai/artifact/A7UVaPRZPNr4cKNAgWWcRD)).

## 1. Purpose, scope and mirror principle

Masjid Pulse v2 takes the verified TV display core and grows it into a full mosque companion that matches the CMZ (ConnectMazjid) feature set: a worshipper app, an admin portal, mosque TV, a public masjid page, website widgets, events with ticketing, giving and services. This blueprint tells the developer what to build, in what order, and how each part is accepted.

**Mirror principle.** The build copies what CMZ does, not how it looks. Names, screens, copy, icons, code and brand identity are Masjid Pulse's own. The logo, green and red palette and the TV-with-heartbeat mark stay as supplied.

**One publish, every channel.** An admin changes a prayer time, announcement or event once. The mobile app, TV screens, public page, website widgets and notifications all read the same published snapshot. This is the product's spine and the reason the TV core already uses versioned snapshots.

**What exists today (commit lineage 9d4cdb8 to b12b56e).**

- Express 5 and TypeScript API, SQLite through better-sqlite3, 14 tables, JWT auth, zod validation, rate limiting, nodemailer.
- Admin SPA and mobile admin PWA.
- TV web display plus Kotlin WebView shell with leanback launcher, boot start and offline cache.
- adhan-js prayer calculation shared by server and TV, iqamah rules, Jumu'ah, announcements, slides, emergency pause, audit log, device pairing.

**Scope change record.** CORE-v2 (section 11) lists the public worshipper app, donations, events and services as outside the core certification and states that any expansion needs a new architecture certification. This blueprint is the input for that certification: it defines the v2 architecture baseline, and each phase in section 14 closes with its own evidence run.

**Product phases.**

| Phase | Outcome | Surfaces touched |
| --- | --- | --- |
| 0 | Core green: CI run, TV hardware test, Node 22 toolchain | API, TV |
| 1 | Worshipper app with mosque finder, Salah, Athan alerts, Qibla, announcements | Mobile, API |
| 2 | Events, RSVP, Hijri calendar, Jumu'ah khatib, feed, Hadith, Iqamah widget | Mobile, admin, TV, API |
| 3 | Giving, services, ticketing with QR check-in | Mobile, admin, web, API |
| 4 | Public masjid page, web widgets, multi-screen TV themes, languages, plans | Web, TV, admin |
| 5 | Home Islamic TV mode, Google listing sync, analytics | TV, web |

## 2. CMZ feature map to Masjid Pulse modules

Twenty-two CMZ capabilities map to Masjid Pulse modules: ten extend code that exists today and twelve are new. CMZ details come from its App Store listing, its published release notes and third-party product summaries (links in section 14). Pricing and fee claims are the vendor's own.

| # | CMZ capability | Masjid Pulse module | Codebase |
| --- | --- | --- | --- |
| 1 | Daily Salah times, location based or masjid based | Salah screen: mosque times from snapshot, or device-location times from adhan-js | Extend |
| 2 | Adhan and Iqamah alerts and reminders | Notification engine (section 10) | New |
| 3 | GPS masjid finder and directory | Masjid directory with geo search (section 5, 6) | New |
| 4 | Follow more than one masjid | Follows table, preferred masjid | New |
| 5 | Qibla compass | Qibla screen using adhan Qibla bearing and device heading | New |
| 6 | Islamic and Hijri calendar, Ramadan and Eid schedules | Calendar module with Hijri conversion and per-masjid special days | New |
| 7 | Events, lectures, youth programs with reminders | Events module with categories and reminders | New |
| 8 | Event RSVP and ticketing, QR check-in | Registrations and tickets (section 11) | New |
| 9 | Announcements and community feed | Announcements exist; add feed, categories, push | Extend |
| 10 | Zakat, sadaqah, general donations, one-time and recurring | Giving module with campaigns, payment adapters | New |
| 11 | Services: nikah, funeral, welfare, consultations | Services directory and requests | New |
| 12 | Daily Hadith with notification | Hadith of the day content table and push | New |
| 13 | Jumu'ah timings with khatib name, Dhuhr replacement | Jumu'ah schedules exist; add khatib field and Dhuhr swap logic | Extend |
| 14 | Home screen with clock and countdown | Home screen reuses TV countdown logic from src/shared/display.ts | Extend |
| 15 | Contact and feedback form, with video | Feedback module with attachments | New |
| 16 | Account, orders, settings, setup wizard | Worshipper accounts, orders list, onboarding wizard | Extend |
| 17 | Admin portal: times, announcements, events, donations, leadership | Admin SPA exists; add events, giving, services, leadership | Extend |
| 18 | Prayer times by manual entry or yearly spreadsheet upload | Manual entry exists; add CSV or XLSX yearly import | Extend |
| 19 | Calculation method, Hijri date, Asr method, time zone | Prayer settings exist; add Hijri offset, sunrise adjustment, high-latitude rule and a minute adjustment per prayer | Extend |
| 20 | Masjid TV on Android TV, Fire Stick, browser; pair many screens | Exists; add per-screen name, theme, layout | Extend |
| 21 | TV extras: countdowns, audio Athan, prayer-time blackout, khatib name, 9 languages | TV feature flags per plan (section 9) | Extend |
| 22 | Public masjid page, website widgets, Google listing, CMZ Safa home TV | Public page, widgets, listing sync, home TV mode (section 12) | New |

Existing and unchanged: pairing, device tokens, snapshots, emergency pause, audit log, tenant isolation. These carry over as the foundation for every new module.

## 3. Architecture and technology

One API and one published snapshot per mosque feed five clients: the worshipper app, the admin portal, the TV displays, the public page and the website widgets. The existing Express service stays the single backend and grows by module.

**Decisions for the developer**

| Area | Decision | Reason |
| --- | --- | --- |
| Mobile app | Flutter, one codebase for Android and iOS, RTL ready | One team ships both stores; shares skills with the Graveyard Locator build |
| Backend | Keep Express 5 and TypeScript; add modules under src/modules/ | Core is tested at 118 tests; no rewrite risk |
| Database | SQLite in WAL mode for Phases 1 and 2; move to PostgreSQL before Phase 3 payments | Payments and ticket stock need row locking and concurrent writes; add a repository layer in Phase 1 so the swap touches one folder |
| Geo search | Bounding box plus haversine on SQLite; PostGIS after the move | Simple and fast for thousands of mosques |
| File storage | Local disk now; S3 compatible object store before Phase 2 | Event and slide images grow quickly |
| Prayer maths | adhan-js on server and TV; adhan-dart on mobile, tested against the same reference cases | Same results on every surface |
| Push | Firebase Cloud Messaging for Android and iOS | One sender, topic per mosque |
| Athan alerts | Scheduled on the device from locally computed times | Fires with no internet and no server load |
| Payments | Provider interface with a local mobile money adapter; other providers plug into the same interface later | Funds go to the mosque's own account; coverage differs by country |
| Public page | Server rendered HTML at /m/{slug} with schema.org markup | Search engines and Google listing need crawlable pages |
| Languages | ICU message files; English, Arabic and Somali first | Matches the first pilot audience; RTL tested from day one |
| Toolchain | Node 22.18, JDK 17, Gradle 8.7, AGP 8.5.2 | Matches the patched CI |

**Request path.** Admin writes go to the API, which validates, stores, and on publish builds a new versioned snapshot. TVs poll every 30 seconds for the snapshot version. The mobile app reads the snapshot on open and on push. Notifications queue in an outbox table and a worker sends them through FCM.

**Public snapshot route (written, first CI run pending).** `GET /api/public/mosques/:id/snapshot` serves the worshipper app without a login. It allows CORS, caches for 60 seconds, answers `?version=N` with `{unchanged: true}`, and allows 60 requests per minute per client. It returns 404 for an unknown mosque or one that has never published, and 400 for a bad id. It follows the pause state and rolls days forward the way the TV poll does. The payload is version, publishedAt, paused, mosque, days, jummah and announcements; slides, donation details and source stay private. Mosques have no slug column yet, so the Flutter client takes the mosque ID, and its server address comes from `--dart-define=MP_API_BASE_URL`.

Clients on the top row talk only to the API. The API owns storage, push and payments, so a change made once reaches the app, TV and web together.

## 4. Roles and permissions

Eight actors cover v2. Three roles exist today (owner, admin, editor); worshipper, door staff, platform admin and device are added, and guest is any visitor without an account. Every check runs on the server and every mosque scoped query filters by mosque_id, as in the current tenant isolation tests.

| Role | Scope | Can do |
| --- | --- | --- |
| Guest | Public | Browse directory, public page, times, events, Qibla; no account |
| Worshipper | Own account | Follow mosques, set alerts, RSVP, buy tickets, donate, request services, send feedback |
| Editor | One mosque | Prayer times, announcements, slides, events, Jumu'ah, services content |
| Admin | One mosque | Everything an editor does, plus devices, giving campaigns, ticket tiers, users below owner |
| Owner | One mosque | Everything an admin does, plus plan, payout account, ownership transfer; the last owner is protected |
| Door staff | One event | Scan tickets and see the check-in list for assigned events only |
| Platform admin | All mosques | Verify mosques, handle directory reports, view platform health; no access to donor details |
| Device | One mosque | Read the published snapshot with a hashed device token |

**Permission matrix (editor, admin, owner)**

| Module | Editor | Admin | Owner |
| --- | --- | --- | --- |
| Prayer times and settings | Edit | Edit | Edit |
| Announcements and slides | Edit | Edit | Edit |
| Events | Edit | Edit | Edit |
| Ticket tiers and refunds | View | Edit | Edit |
| Giving campaigns | View | Edit | Edit |
| Payout account | None | View | Edit |
| Devices and pairing | None | Edit | Edit |
| Users and invitations | None | Edit | Edit |
| Plan and billing | None | View | Edit |
| Audit log | View | View | View |

Design choice: publish sits with admin and owner. Editors save drafts and an admin publishes, which keeps the TV on approved content only. The developer checks this against the current role code and aligns it.

## 5. Data model additions

v2.1 adds 23 tables and changes 4 existing ones, taking the schema from 14 to 37 tables. Each table ships as a numbered migration with a rollback and tests in the same commit.

**Conventions.** Money is an integer in minor units with an ISO currency code. Timestamps are UTC ISO strings and each mosque stores its IANA time zone. Public content is soft deleted. Every admin write adds an audit_logs row, which the database keeps append-only. Personal data (donor name, email, phone) lives only in the tables marked PII.

**New tables**

| Table | Key columns | Notes |
| --- | --- | --- |
| mosque_profiles | mosque_id, slug, lat, lng, address, city, country, phone, website, facilities, languages, social_links, verified_at | Public directory record; unique slug; index on lat and lng |
| follows | user_id, mosque_id, is_primary | One primary mosque per user |
| push_installs | id, user_id, platform, push_token, locale, time_zone, last_seen | Token removed when the provider reports it invalid |
| alert_preferences | user_id, mosque_id, prayer, athan, iqamah, lead_minutes, sound | Row per prayer; null mosque_id means device location times |
| events | id, mosque_id, title, description, category, starts_at, ends_at, venue, speaker, image_id, capacity, registration_mode, status, recurrence_rule | registration_mode is none, rsvp or ticketed |
| ticket_tiers | id, event_id, name, price_minor, currency, stock, sale_start, sale_end | Stock decrements inside one transaction |
| registrations | id, event_id, user_id, email, tier_id, quantity, status, payment_id | PII |
| tickets | id, registration_id, code, status, checked_in_at, checked_in_by | code is a signed token for QR |
| event_staff | event_id, user_id | Door staff assignment |
| campaigns | id, mosque_id, title, kind, goal_minor, currency, starts_at, ends_at, status | kind is zakat, sadaqah, waqf or general |
| donations | id, campaign_id, user_id, donor_name, donor_email, amount_minor, currency, provider, provider_ref, fee_minor, recurring_id, status | PII; written only from verified provider webhooks |
| recurring_gifts | id, user_id, campaign_id, amount_minor, interval, provider_ref, status | PII |
| payout_accounts | mosque_id, provider, external_account_id, status | Owner only |
| services | id, mosque_id, kind, title, description, contact, active | kind is nikah, janazah, welfare, counselling or other |
| service_requests | id, service_id, user_id, message, status | PII |
| special_days | id, mosque_id, date, kind, label, hijri_date | kind is eid_prayer, eid_event, ramadan_start, iftar, suhoor, taraweeh, laylatul_qadr or khutbah_special |
| hadith_of_day | id, text_ar, text_translated, language, reference, publish_date | Dataset licence recorded in the repository |
| feedback | id, user_id, mosque_id, kind, body, media_id | PII |
| notification_outbox | id, mosque_id, kind, audience, payload, send_at, status, attempts | Worker drains it |
| subscriptions | mosque_id, plan, status, period_end, provider_ref | Plans in section 13 |
| directory_reports | id, mosque_id, reporter_id, reason, status | Platform admin queue |
| media | id, mosque_id, kind, path, bytes, mime | Replaces direct disk paths |
| leadership_members | id, mosque_id, name, role, photo_id, sort_order, visible | Public leadership directory; photo comes from media; editors save drafts and admins publish |

**Changed tables**

- jummah_schedules gains khatib_name, topic and replaces_dhuhr.
- devices gains screen_name, theme, orientation, language, feature_flags and last_seen_at.
- announcements gains category, pinned, push and expires_at handling for the feed.
- prayer settings gain sunrise_offset_min, high_latitude_rule (none, middle_of_night, seventh_of_night or angle_based), a minute adjustment per prayer from minus 30 to plus 30, and the minutes of each prohibited prayer window (after Fajr, around the sun at its height, before Maghrib).

## 6. API specification

The API is REST over JSON under /api/v2, versioned so the live v1 TV endpoints keep working for installed screens. Every route validates input with zod, returns the standard error shape, and sits behind the existing rate limiter. Lists use cursor paging with a limit of 50 by default.

**Conventions.** Public routes need no token. Account routes take a worshipper JWT. Mosque routes take a staff JWT and check the mosque role. TV routes take the device token. Idempotent writes (registrations, donations) accept an Idempotency-Key header and store it for 24 hours.

| Area | Method and path | Access | Purpose |
| --- | --- | --- | --- |
| Directory | GET /mosques?lat&lng&radius_km&q | Public | Nearby and text search, sorted by distance |
| Directory | GET /mosques/{slug} | Public | Profile, facilities, leadership, social links, published times, next events |
| Directory | POST /mosques/{id}/reports | Worshipper | Report wrong details |
| Salah | GET /mosques/{id}/times?from&to | Public | Published days; calculated days beyond the window |
| Salah | GET /times/calculate?lat&lng&method&madhab&date | Public | Device location times for users with no mosque |
| Calendar | GET /mosques/{id}/special-days?year | Public | Eid, Ramadan, specials |
| Follows | PUT /me/follows/{mosqueId}, DELETE same, PATCH primary | Worshipper | Follow, unfollow, set primary |
| Alerts | GET and PUT /me/alert-preferences | Worshipper | Per prayer Athan and Iqamah settings |
| Push | POST /me/installs | Worshipper or guest | Register or refresh a push token |
| Feed | GET /me/feed?cursor | Worshipper | Announcements and events from followed mosques |
| Announcements | GET /mosques/{id}/announcements | Public | Published, unexpired |
| Events | GET /events?mosque&from&category | Public | Upcoming events |
| Events | GET /events/{id} | Public | Detail with tiers and remaining stock |
| RSVP | POST /events/{id}/registrations | Worshipper | Free RSVP or ticket purchase start |
| Tickets | GET /me/tickets; GET /tickets/{id}/qr | Worshipper | Wallet and QR payload |
| Check-in | POST /events/{id}/check-in {code} | Door staff | Marks ticket used once |
| Giving | GET /mosques/{id}/campaigns | Public | Active campaigns with progress |
| Giving | POST /campaigns/{id}/donations | Public | Creates a provider checkout session |
| Giving | POST /webhooks/{provider} | Provider signature | Confirms payment, writes donation |
| Giving | GET /me/donations | Worshipper | Receipts and recurring gifts |
| Services | GET /mosques/{id}/services; POST /services/{id}/requests | Public, Worshipper | Directory and request |
| Hadith | GET /hadith/today?lang | Public | Hadith of the day |
| Feedback | POST /feedback | Worshipper or guest | Message with optional video |
| Account | POST /auth/register, login, refresh, forgot, reset, verify | Public | Extends existing auth to worshippers |
| Account | DELETE /me | Worshipper | Deletes the account and personal data |
| Admin | CRUD /manage/events, tiers, campaigns, services, special-days | Editor, Admin | Content management |
| Admin | POST /manage/times/import | Editor, Admin | CSV or XLSX yearly timetable |
| Admin | POST /manage/publish | Admin | Builds the next snapshot and queues push |
| Admin | GET /manage/analytics | Admin | Counts in section 13 |
| TV | GET /tv/snapshot (existing) | Device | Adds events, campaigns progress, khatib, theme |

**Error shape.** Every error returns status, a stable code string, a message in the request language and a request id.

**Snapshot v2.** The snapshot JSON adds events (next 14 days), special days, giving progress, screen settings and the language pack version. The version number still increments once per publish, so the 30-second TV poll stays a single small request.

## 7. Worshipper mobile app: screens and flows

The app opens on Home with the next prayer countdown and works offline after the first sync. Navigation is five bottom tabs: Home, Salah, Masjids, Events, More. A first-run wizard sets language, location or mosque, calculation method and alerts in four steps and finishes in under two minutes.

**Interim PWA.** A worshipper alerts PWA exists as a temporary test surface for push and admin flows over an HTTPS tunnel. It sits outside Phase 1 scope and does not replace the Flutter app, because only the on-device scheduler delivers Athan with no internet.

**Screens**

| Screen | What it shows | Behaviour the developer builds |
| --- | --- | --- |
| Setup wizard | Language, mosque or location, method and Asr, alerts, notification permission | Skippable steps; saves defaults; asks for permissions at the step that needs them |
| Home | Clock, Hijri date, next prayer and countdown, today's times, pinned announcement, next event | Reuses src/shared/display.ts logic; countdown ticks each second without network |
| Salah | Five prayers, sunrise, Jumu'ah with khatib, iqamah times | Toggle between followed mosque and device location; live preview when settings change; Friday replaces Dhuhr with Jumu'ah |
| Athan settings | Per prayer Athan, Iqamah, lead minutes, sound | Writes local schedules and syncs preferences to the server |
| Masjid finder | Map and list, distance, open now, facilities | Geo search with radius slider; text search; permission denied falls back to city search |
| Masjid detail | Times, address, directions, contact, events, services, giving, follow button | Share link opens the public page |
| Qibla | Compass needle, bearing in degrees, distance to the Kaaba | Uses heading sensor; shows a calibration hint when accuracy is low |
| Calendar | Hijri and Gregorian month, Ramadan and Eid, mosque events | Mosque special days overlay calculated dates; admin Hijri offset applied; Ramadan entries show iftar, suhoor, taraweeh and laylatul qadr schedules |
| Events | Upcoming list, category filter, detail, RSVP or ticket buy | Add to device calendar; reminder alert 24 hours and 1 hour before |
| Tickets | Wallet of QR tickets | QR renders offline; brightness boost on open |
| Feed | Announcements and event posts from followed mosques | Newest first; pinned on top; pull to refresh; unread badge |
| Giving | Campaigns with progress, amount picker, one-time or recurring | Opens provider checkout in a secure web view; receipt saved in Account |
| Services | Nikah, funeral, welfare, counselling listings | Request form sends to the mosque contact and shows status |
| Hadith | Hadith of the day with reference | Daily notification optional; share as text |
| Account | Profile, followed mosques, orders, donations, tickets | Delete account button removes personal data |
| Settings | Language, theme, units, calculation defaults, notifications | Dark mode, text scaling to 200 percent, RTL layout |
| Contact and feedback | Message form with optional photo or video | Uploads over Wi-Fi or mobile data with a size limit of 50 MB |
| Iqamah widget | Next prayer and its iqamah on the home and lock screen | Android app widget and iOS widget read the cached snapshot and refresh after every schedule rebuild; Phase 2 |

**Key flows**

1. Find and follow: open Masjids, allow location, pick a mosque, tap Follow, then choose alerts when ready; the Salah tab now shows that mosque's times.
2. Athan alert: the device schedules alerts from stored times, 7 days ahead on Android and 5 days ahead on iOS (iOS keeps at most 64 pending local notifications, and 5 prayers with Athan and Iqamah use 10 a day); a daily background task and every app open refresh the schedule.
3. RSVP: Events, pick event, choose tier, confirm; free events issue a ticket at once; paid events go to checkout and return with a ticket.
4. Give: Giving, choose campaign and amount, pay on the provider page, return to a receipt.

**Offline rules.** The app stores the last snapshot, the next 30 days of calculated times, tickets and followed mosques. Screens that need the network show the cached data with a last updated time.

**Quality targets.** Cold start to Home under 2 seconds on a mid-range Android phone. Crash-free sessions above 99.5 percent in the pilot. All text readable at 200 percent scale. Screen reader labels on every control.

## 8. Admin portal additions

The admin SPA keeps its current screens (Today, Prayers, Jummah, Announcements, Slides, Devices, Users, Audit, Settings) and adds seven: Events, Check-in, Giving, Services, Profile and directory, Analytics, and Plan. All of it stays inside the mobile friendly layout so a volunteer can work from a phone.

| Screen | What the admin does | Details |
| --- | --- | --- |
| Today | Sees the unpublished changes banner and a push preview | Publish button shows what changes on TV, app and public page before confirming |
| Prayers | Enters times by hand, imports a yearly CSV or XLSX, or uses automatic times | Import shows a preview grid with row errors before saving; settings add Hijri day offset, time zone, Asr method, sunrise adjustment, high-latitude rule and a minute adjustment per prayer from minus 30 to plus 30 |
| Jummah | Sets time, khatib name and topic per Friday | Khatib shows on TV and app; one switch replaces Dhuhr on Fridays |
| Events | Creates events, recurring series, tiers, capacity, images | Draft, published and cancelled states; cancelled events notify registrants |
| Check-in | Opens the door list and scans QR codes with the phone camera | Works offline and syncs when back online; second scan of a ticket shows the first scan time |
| Giving | Creates campaigns, sets goals, views donations and receipts | Donor details visible to admin and owner only; CSV export for the treasurer |
| Services | Lists services and answers requests | Status new, in progress, done |
| Profile and directory | Edits address, map pin, photos, facilities, languages, leadership list, social links | Map pin picker; the verification request goes to the platform admin queue |
| Announcements | Writes posts with category, pin, push toggle, expiry | Character count for TV fit; image optional |
| Devices | Pairs screens by code, names each, sets theme, orientation, language; sees Online or Offline with the last active time, Offline after three missed polls | See section 9 |
| Users | Invites editors, admins, door staff | Existing invitation flow reused |
| Analytics | Followers, alerts on, event views, RSVPs, tickets sold, donations total | Date range filter; numbers read from counters, not raw tables |
| Plan | Shows plan, features, billing state | Owner only; links to checkout |
| Audit | Every change with user and time | Existing append-only log, extended to new modules |

**Publish flow.** Editors save drafts. An admin opens Today, reviews the change list, and publishes. Publish builds the snapshot, bumps the version and queues one push for changes marked as notify. A failed push never blocks the snapshot.

**Bulk times import.** The importer accepts one row per day with columns date, fajr, sunrise, dhuhr, asr, maghrib, isha and optional iqamah columns. It converts all times to the mosque time zone, flags missing days, and keeps the previous year's data until the new import is saved.

## 9. TV display additions

The TV stays the anchor of the product. v2 keeps the ES5 bundle for old smart TVs and the Kotlin WebView shell, and adds per-screen settings, audio Athan, prayer-time blackout, events and giving slides, and nine display languages.

**Per-screen settings** (Devices screen, saved on the device record)

- Screen name, such as Main Hall or Wudu Area.
- Theme: Classic Green, Dark, Light, and a high-contrast theme for large halls.
- Orientation: landscape or portrait, with layouts tested at 1920 by 1080 and 1080 by 1920.
- Language: English, Arabic, Somali, Urdu, Bengali, Turkish, French, Indonesian, Malay. The list is a proposal for the pilot audience; the developer ships English, Arabic and Somali first and adds the rest as translation files arrive.
- Slide mix: which of prayer table, announcements, events, giving goal and Hadith rotate, and for how many seconds each.
- Status: Online, or Offline with the last active time after three missed polls, from last_seen_at written on each snapshot poll.

**New display behaviours**

| Behaviour | Specification | Plan flag |
| --- | --- | --- |
| Countdown | Next prayer and Iqamah countdown in large type; turns accent colour in the last 5 minutes | Base |
| Khatib name | Friday card shows khatib and topic from Jummah schedule | Prayer+ |
| Audio Athan | Plays the chosen Athan file at the Athan time; volume set in admin; Android shell lifts the WebView autoplay limit | Prayer+ |
| Prayer blackout | Screen goes black for N minutes after Iqamah, N set per prayer from 0 to 30; wakes on remote press | Prayer+ |
| Events slide | Next 3 events with date, time, venue | Base |
| Giving slide | Campaign title, goal bar, QR code that opens the donation page | Generosity |
| Hadith slide | Hadith of the day in screen language | Base |
| Emergency pause | Existing behaviour kept | Base |
| Offline banner | Existing Online or Offline status bar kept | Base |
| Ramadan slide | The day's iftar, suhoor, taraweeh and laylatul qadr entries from special_days, shown from the first day of Ramadan | Base |
| Prohibited prayer times | Slide shows the windows after Fajr, around the sun at its height and before Maghrib; the mosque sets the minutes of each window in admin because schools of thought differ | Owner decision |

**Android shell tasks**

- Pairing screen shows the 5 digit code and the server address; naming happens in admin after pairing.
- Cleartext traffic is limited to the local development build; release builds use HTTPS only.
- Audio plays through a native MediaPlayer bridge when WebView audio is blocked by the manufacturer build.
- Blackout uses a full-screen black view rather than a hardware screen-off, so the TV stays reachable.
- Boot start, keep-screen-on and crash restart keep their current behaviour; each is checked on real hardware (section 14).

**Hardware matrix for acceptance.** One Google TV or Android TV device, one Fire TV Stick, one TV with an old browser (LG webOS 3 or 4 class) for the web display at /tv/. Each device runs the same checklist: pair, publish, update within 30 seconds, offline for 10 minutes, power cycle, overnight keep-screen-on.

## 10. Notifications and Athan engine

Prayer alerts are scheduled on the phone from locally stored times, so they fire with no internet. Server push carries everything else. CMZ's own release notes list fixes for Athan and prayer-time mismatches, so this engine gets a parity test from day one.

| Notification | Channel | Trigger | Default |
| --- | --- | --- | --- |
| Athan | Local | Prayer time from followed mosque or device location | On |
| Iqamah | Local | Iqamah time minus lead minutes | On, 10 minute lead |
| Jumu'ah reminder | Local | Friday, 60 minutes before | On |
| Event reminder | Local | 24 hours and 1 hour before RSVP | On for RSVPs |
| Announcement | Push | Admin publishes with notify on | On, max 3 a day per mosque |
| Times changed | Silent push | Admin publishes a time change | On; app reschedules alerts |
| Hadith of the day | Local | Chosen time | Off |
| Ticket update | Push | Event cancelled or changed | On |
| Receipt | Email | Donation or ticket confirmed | On |

**Rules for the engine**

- One scheduler class owns all local alerts. It clears and rebuilds the whole schedule on any settings or times change.
- Android uses exact alarms for Athan. If the user denies the exact alarm permission, the app falls back to inexact delivery and shows a banner that explains the drift.
- iOS custom Athan sounds are under 30 seconds, the platform limit for notification sounds. Alerts use the time-sensitive level so they pass focus filters when the user allows it.
- Android notification channels: Athan, Iqamah, Events, Announcements, Hadith, each with its own sound and volume.
- A first-run help card explains battery optimisation settings for makers known to stop background apps, with a deep link to the system setting.
- Push goes through the notification_outbox table. A worker sends in batches, retries with back-off up to 5 attempts, drops invalid tokens, and records each send.
- Each mosque has a topic. A user who follows three mosques subscribes to three topics.
- Quiet hours default to 22:00 to 04:00 local time for announcements only; Athan and Iqamah ignore them.
- Every push carries a route, mosque_id and entity id, so a tap opens the right screen for the right followed mosque from the closed, background and foreground states.
- Follow works with notifications switched off; the app offers alerts afterwards in the follow flow and in Athan settings.

**Parity test.** For 12 reference locations across 8 time zones, including two with daylight saving changes and one high latitude, a test compares adhan-js on the server, adhan-js on the TV and adhan-dart on mobile for every day of a year. The three outputs match to the minute. The test runs in CI on every change to prayer code and the reference table lives in the repository. The table also covers each high-latitude rule, a sunrise adjustment and per-prayer adjustments of minus 30, 0 and plus 30 minutes, and adds Oslo and Tromso.

## 11. Giving, services and ticketing

Money moves straight from the donor to the mosque's own payment account. Masjid Pulse never holds funds, which keeps the platform out of custody and matches how CMZ describes its flow (gifts go to the mosque's own Stripe account). The platform records, reconciles and reports.

**Payment provider interface**

```ts
interface PaymentProvider {
  createCheckout(input: { mosqueId; campaignId?; ticketOrderId?; amountMinor; currency; recurring?; returnUrl; idempotencyKey }): Promise<{ url: string; providerRef: string }>;
  verifyWebhook(rawBody: Buffer, signature: string): ProviderEvent;
  refund(providerRef: string, amountMinor?: number): Promise<void>;
  onboardingLink(mosqueId: string): Promise<string>;
}
```

Phase 3 ships one adapter: local mobile money, built for Somaliland first. The interface stays open for other providers later. The developer confirms API access and merchant terms with each local mobile money operator before building that adapter; until then the interface and a test double cover the flows.

**Gateway and wallets.** The adapter is built against Sifalo Pay, a gateway that lists ZAAD (Telesom, the dominant wallet in Somaliland), e-Dahab (Somtel), EVC Plus (Hormuud), Sahal and Premier Wallet, plus Mastercard and Visa cards. One merchant account therefore reaches the four wallets Somaliland donors use, and the mosque is paid through its own Sifalo Pay account. Wallet payments that wait for the donor to approve on their phone stay pending instead of failing, so the donation record carries a pending state until the gateway confirms. WaafiPay stays on the list as a second candidate; the listing found for it names ZAAD, EVC Plus and Sahal and does not name e-Dahab.

**Refund coverage per wallet.** Sifalo Pay's own WooCommerce plugin documents refunds through its API as full refunds for ZAAD. The same documentation names no refund route for e-Dahab, EVC Plus, Sahal or cards, so the Phase 3 gateway test measures a refund on each of the four wallets and on a card, and the ticketing refund rules are written from those results. Until that run is complete, the refund rules apply the ZAAD full-refund path and treat the other wallets as manual refunds through the mosque's own account.

**Donation flow**

1. The app calls POST /campaigns/{id}/donations with amount, currency and an Idempotency-Key.
2. The API writes a donation row with status created and returns the provider checkout URL.
3. The donor pays on the provider page.
4. The provider calls POST /webhooks/{provider}. The API verifies the signature, then sets status to paid and stores the provider reference.
5. A receipt email goes out and the campaign total updates the next snapshot.
6. A failed or abandoned checkout expires after 24 hours and the row moves to expired.

The amount shown in the app never counts as paid until the webhook confirms it. Webhook handling is idempotent on provider reference.

**Giving rules**

- Campaign kinds: zakat, sadaqah, waqf and general. The mosque writes its own wording for what each fund covers.
- Recurring gifts: weekly, monthly or on Fridays; the donor manages and cancels from Account.
- Anonymous option hides the donor name from the mosque's public totals while the mosque still holds the record for receipts.
- Fee line: the checkout page shows the provider's processing fee and the platform fee, so the donor sees the total. The platform fee for v2 is a plan decision (section 13).

**Ticketing**

- Free RSVP issues a ticket at once. Paid events create an order, hold stock for 15 minutes, and release it if payment does not complete.
- Stock decrement and order creation run in one database transaction, which prevents overselling the last ticket.
- A ticket is a row plus a signed code (HMAC over ticket id and event id). The QR holds the code; the server checks the signature and marks the ticket used with one atomic update.
- A second scan returns the first scan time and the door staff name.
- Refunds go through the provider and move the ticket to refunded; stock returns to the tier.

**Services**

A mosque lists services such as nikah, funeral arrangements, welfare and counselling, each with a description and contact. A worshipper sends a request from the app; the mosque sees it in the admin Services screen and updates its status. The platform stores the request text and contact only for the mosque that received it.

## 12. Public page, website widgets and Google listing

Every mosque gets a public page and embeddable widgets that read the same published snapshot as the TV and the app. A change on Monday morning shows everywhere without a second edit.

**Public masjid page at /m/{slug}**

- Server rendered HTML, no login, mobile first, in the mosque's languages.
- Sections: header with name and address, today's times with next prayer, Jumu'ah, announcements, upcoming events with RSVP and ticket buttons, services, giving campaigns, leadership, social links, map and directions, and download buttons for the app.
- schema.org markup for Mosque or PlaceOfWorship and Event, an Open Graph card for sharing, a sitemap and a canonical URL.
- A QR code of the page URL is generated in admin for printing at the door.

**Website widgets**

| Widget | Shows | Embed |
| --- | --- | --- |
| Prayer times | Today, next prayer, Jumu'ah | One script tag with data-mosque and data-module |
| Events | Next N events with RSVP link | Same script, data-module=events |
| Announcements | Latest N posts | Same script, data-module=announcements |
| Donate button | Opens campaign checkout | Same script, data-module=donate |

The script injects an iframe from /widget/{module}?mosque={slug}. The widget routes send a frame-ancestors policy that allows any site, while admin and account routes keep frame blocking. Widgets use the mosque's theme colours and cache for 60 seconds.

**Google listing**

Mirroring CMZ's Google listing sync needs the Google Business Profile API. The developer starts the access application in Phase 4, because approval and the mosque owner's OAuth consent decide when it works. The plan has two layers:

1. Always on: schema.org markup, a sitemap and a printable instruction sheet so the mosque can claim and update its listing by hand.
2. After approval: an Owner button, Connect Google listing, that grants access and lets publish push opening hours, Jumu'ah posts and event posts.

**Home Islamic TV mode (CMZ Safa equivalent, Phase 5)**

A home version of the TV display at /tv/home that uses device location for times, a Hijri date, Athan audio and a clean clock. Quran audio is out of the first release; adding it starts with a licence check on the recitation source.

**Live khutbah slide (Phase 5 option).** A TV slide plays a stream URL the mosque supplies during Jumu'ah, then returns to the rotation. Bandwidth cost, stream hosting and recording rights are owner decisions recorded before any build.

## 13. Plans, branding, privacy, security and non-functional targets

**Plans.** CMZ publishes a free core plan and paid add-on packages, billed monthly or yearly (vendor figures from a third-party summary, below). Masjid Pulse mirrors the structure with four plans and keeps the free plan complete enough to run every screen of one mosque. The prices are a proposal for the owner to set; the code reads plan features from a plans table so prices change without a release. The plans table carries a screens_limit column that is empty for Core.

| Plan | Includes | CMZ benchmark (USD a month, billed yearly) | Masjid Pulse proposal |
| --- | --- | --- | --- |
| Core | 1 admin, unlimited TV screens with name, theme and orientation, the display languages shipped, times, announcements, public page, directory listing, app | Free | Free |
| Prayer+ | Extra themes, audio Athan, blackout, khatib name | 9.99 | Owner decision |
| Generosity | Campaigns, recurring gifts, giving slide, receipts | 9.99 | Owner decision |
| Community | Events, ticketing, check-in, services, analytics, extra admins | 29.99 | Owner decision |

CMZ also states 0 percent platform fees on donations and tickets, with the payment provider's own fees still applying. The fee model for Masjid Pulse is an owner decision recorded before Phase 3 starts.

**Brand tokens.** Taken from the supplied logo: deep green near #004F47, signal red near #F7291F, near black #111A1E, warm white #F8F8F0, with a bold serif wordmark. The developer samples exact values from the source file and stores them as design tokens (colour, type scale, spacing, radius) shared by the app, admin, TV and public page. The TV-with-heartbeat mark is the app icon, splash and favicon.

**Privacy and data**

- Collected data: email, name, push token, followed mosques, optional location. Location is read only while the app is open for finder and Qibla, and never stored on the server except as the mosque search radius result.
- Store labels, privacy policy and an in-app privacy page ship before the first store submission.
- Account deletion removes profile, tokens, follows, alerts and feedback within 30 days; donation and ticket records keep only what the mosque's accounting needs, stripped of contact details where the law allows.
- Donor and requester details are visible to the owning mosque's admins only.
- Children: the app asks no age and shows no ads or trackers.

**Security controls carried into v2**

- Security headers on every route: CSP, frame protection, HSTS and referrer policy, with the widget routes as the documented exception.
- Dummy bcrypt hash with a valid 60 character form for unknown emails, so login timing matches.
- Pairing codes longer than 5 digits for new devices, with attempt limits per code and per address.
- Registration confirms email before publish, pair or donate; register responses stay identical for existing and new emails.
- Webhook signatures verified on the raw body; payment secrets live in environment variables only.
- Rate limits move from in-memory to a shared store when the service runs on more than one process.
- Dependency audit, CodeQL and a licence report run in CI.

**Non-functional targets**

| Area | Target |
| --- | --- |
| TV update latency | Published change visible within 30 seconds online |
| TV cold start with cache | Under 5 seconds |
| API p95 on read routes | Under 300 ms at 500 requests a second on one small server |
| App cold start | Under 2 seconds on a mid-range Android phone |
| Push delivery | 95 percent of a mosque's followers within 60 seconds of publish |
| Availability | 99.5 percent monthly for API and public pages |
| Backups | Daily database backup, restore tested monthly |
| Accessibility | Text scales to 200 percent, contrast ratio 4.5 to 1, screen reader labels on all controls |
| Languages | English, Arabic, Somali at launch; RTL passes the same screen tests as LTR |

## 14. Delivery plan, acceptance tests, CI, open decisions and sources

Thirteen two-week sprints (0 to 12) deliver phases 0 to 4 in about 26 weeks for a team of two to three developers, and phase 5 follows (an assumption; the owner adjusts it to the real team). Each phase closes with a gate: a CI run URL, captured logs and device evidence, then an updated certification document written from that evidence.

**Sprint plan**

| Sprint | Phase | Deliverable |
| --- | --- | --- |
| 0 | 0 | Patched CI green on GitHub; TV hardware checklist run; L3 numbers re-run on Node 22.18; CORE-v3 issued |
| 1 | 1 | Repository layer, migrations for profiles, follows, installs, alerts, media; worshipper auth; directory API; Flutter app skeleton with design tokens |
| 2 | 1 | Home, Salah, Athan scheduler, parity test, Qibla |
| 3 | 1 | Masjid finder, follows, push worker, announcement feed; Android closed beta |
| 4 | 2 | Events API and admin Events; Hijri calendar and special days |
| 5 | 2 | Jumu'ah khatib, Hadith, Iqamah widget, TV events slide, yearly timetable import |
| 6 | 2 | iOS TestFlight, store listings, privacy pages; Phase 2 gate |
| 7 | 3 | PostgreSQL move, payment interface, mobile money adapter, campaigns |
| 8 | 3 | Donations, recurring gifts, receipts, services |
| 9 | 3 | Ticketing, QR check-in; Phase 3 gate |
| 10 | 4 | Public masjid page, website widgets |
| 11 | 4 | TV themes, languages, audio Athan, blackout, multi-screen |
| 12 | 4 | Plans and billing, analytics; Phase 4 gate |
| 13 and later | 5 | Google listing sync, home TV mode, optional live khutbah slide |

**Acceptance by phase**

| Gate | Evidence the developer produces |
| --- | --- |
| Phase 0 | Green GitHub Actions run for both jobs; APK hash and install log from the emulator job; real device run on one Android TV and one Fire TV with screenshots and logcat |
| Phase 1 | Parity test passes for 12 locations; Athan fires on three Android and two iOS phones with airplane mode on, using the Flutter on-device scheduler; the worshipper PWA does not count toward this gate; finder returns a mosque within 5 km in under 1 second; closed beta of 20 users for 2 weeks with crash-free sessions above 99.5 percent |
| Phase 2 | RSVP to check-in journey on two phones; Hijri dates match a reference table for 3 years; TV shows khatib and events within 30 seconds of publish |
| Phase 3 | Test-mode donation, recurring gift, refund and ticket purchase end to end; oversell test with 50 parallel buyers on a 10 ticket tier sells exactly 10; webhook replay creates no duplicate donation |
| Phase 4 | Widget embeds on a plain HTML page and a WordPress page; public page passes a mobile performance check; plan flags switch TV features on and off |

**Test and CI changes**

- Keep the 118 existing tests green; add API tests per module in the same pull request as the module.
- Add a Flutter job: format, analyze, unit and widget tests, a release build of the Android app bundle.
- Add a migration test that applies all migrations to an empty database and to a copy of the v1 pilot database, then runs the rollbacks.
- Add the prayer parity test and a snapshot contract test that fails when a TV-facing field changes without a version bump.
- Add Playwright runs for the admin and public page flows, so the browser journeys leave the manual script.
- Store each run's summary (commit, tool versions, APK or AAB hash) as a CI artifact for the evidence register.
- Add the CMZ fault test pack, 17 cases, to the Phase 1, Phase 2 and Phase 3 gates as listed in the companion document; 12 cases belong to Phase 1.

**Suggested repository layout.** apps/api (existing src), apps/admin and apps/tv (existing public folders), apps/mobile (Flutter), android-tv (existing), packages/shared (display and prayer logic, used by API, TV and a Dart port), docs/ (blueprint, certifications, evidence).

**Open decisions for the owner**

- [ ] Confirm Flutter for the worshipper app.
- [ ] Choose the first launch countries, which sets payment adapters and languages.
- [ ] Set plan prices and the platform fee on donations and tickets.
- [ ] Choose hosting region and the object storage provider.
- [ ] Pick the Hadith dataset and the Athan recordings, with licence terms stored in the repository.
- [ ] Open Apple Developer (99 USD a year) and Google Play (25 USD one time) accounts under the legal entity that will own the app.
- [ ] Start the Google Business Profile API access application.
- [ ] Decide the pilot mosque for Phase 1 and Phase 2 beta.
- [ ] Decide whether the live khutbah slide enters Phase 5, with stream hosting and recording rights.

**Sources**

- [CMZ (ConnectMazjid) App Store listing](https://apps.apple.com/app/id6446208222): features, modules, release notes v4.23.0 to v4.25.0.
- [ConnectMazjid summary on Gappsy](https://www.gappsy.com/tools/connectmazjid/): admin portal, TV, widgets, donations, ticketing, plans and published prices (vendor claims, third-party page).
- [The Islamic Information article on CMZ](https://theislamicinformation.com/?p=68380): announcements, events, ticketing, fundraising, services, TV display.
- [CMZ web app landing page](https://app.connectmazjid.com/?utm_source=cm&utm_medium=social&utm_content=referral): general claims only; the page lists no feature screens.
- Internal: MP-IMPL-CERT-2026-10-11-CORE-v2, the 19 November 2026 Gradle and Android TV evidence pack, and the CI unblock patch.
- Platform limits in sections 7 and 10 (iOS 64 pending local notifications, 30 second notification sounds, store fees) are stated from Apple and Google documentation as the author knows it; the developer confirms them against current documentation before building.
- [CMZ vs Masjid Pulse: Verified Feature Comparison and Certification Test Pack](https://claude.ai/artifact/A7UVaPRZPNr4cKNAgWWcRD): source of the nine version 2.1 amendments and the 17-case test pack.

Web sources read on 21 November 2026 and 30 November 2026 (version 2.1).
