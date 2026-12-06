# Project Handover: Masjid Pulse

## 1. Project Overview

- **What it does:** Masjid Pulse is a free prayer-time system for mosques. A TV in the prayer hall shows the day's prayer times, iqamah countdowns, announcements and slides. The mosque team manages everything from an admin web app, and worshippers get prayer times, Qibla and Salat alerts on their phones.
- **AI builder used:** Claude Code (Claude) for this repository. The separate Lovable web app "Masjid Community Pulse" (repo `Gorse-Hill/masjid-community-pulse`) was built in Lovable.
- **Live URL:** https://masjid-pulse.fly.dev
  - Admin: `/admin/`
  - TV display: `/tv/` (add `?audio=on` to play the Adhan)
  - Phone page (installs from Safari with Add to Home Screen): `/phone/`
  - Health check: `/api/health`
- **Code repository:** https://github.com/Gorse-Hill/Masjid-Pulse
- **Android phone app download:** https://github.com/Gorse-Hill/Masjid-Pulse/releases/tag/phone-latest (file `salat-alert.apk`, rebuilt by CI on every merge to `main`)

---

## 2. Tech Stack & Services

- **Server:** Node.js 22.18.x, Express 5, TypeScript. One process serves the API, the admin app, the TV display and the public pages.
- **Admin app:** plain browser JavaScript single-page app, installable as a PWA (manifest and service worker in `public/admin/`).
- **TV display:** browser JavaScript bundled to ES5 (`npm run build:web`), also packaged as an Android TV app.
- **Database:** SQLite through `better-sqlite3`, WAL mode. File at `/data/masjid-pulse.db` on Fly, with slide uploads in `/data/uploads`.
- **Authentication:** email and password with JWT for users. Devices (TVs) pair with a one-time 5-digit code and then hold a hashed device token. Roles are owner, admin and editor, checked on the server.
- **Prayer times:** `adhan` (adhan-js) computes times from the mosque's latitude, longitude, timezone and method. The same logic is checked for matching results in CI across three timezones.
- **Android apps** (`android-tv/`): Kotlin. `app/` is the TV app. `mobile/` is the native Salat Alert phone app for Android 8 and newer, using alarm-clock alarms so alerts ring with the phone locked.
- **iPhone app code** (`mobile/`): Flutter. Builds unsigned in CI. The TestFlight route opens once an Apple Developer account is in place.
- **Hosting:** Fly.io, app `masjid-pulse`, region `jnb`, volume `masjid_data` mounted at `/data`, one always-on machine. Deploys go out automatically after CI passes on `main` (`.github/workflows/deploy.yml`).
- **Third-party services:**
  - SMTP for email (Gmail App Password is the documented setup). Without SMTP, emails are written to the server log and new registrations are marked verified.
  - GitHub Actions for CI, deploys and the phone app release.
  - Adhan audio: `public/tv/audio/` with sources and stated terms in `AUDIO-LICENSES.md`.

---

## 3. Local Setup & Environment Variables

To run the project locally:

1. Clone the repository and run `npm install`.
2. Copy `.env.example` to `.env` and fill in the values. Secret values stay in the password manager.
3. Run `npm run build`, then `npm run seed` for a demo mosque, then `npm start`. Open http://localhost:3000. For live reload use `npm run dev`.

Demo login after seeding: `demo@masjidpulse.local` / `demo-password-123` (local database only).

**Environment variables (names only):**

- `NODE_ENV=`
- `PORT=` (default 3000, Fly uses 8080)
- `APP_URL=` (public base URL, used in email links)
- `JWT_SECRET=` (the server reads this at start in production, and it also signs email tokens)
- `DATABASE_FILE=`
- `UPLOAD_DIR=`
- `MAX_SLIDE_BYTES=`
- `TRUST_PROXY=`
- `HTTPS_REDIRECT=`
- `SMTP_HOST=`
- `SMTP_PORT=`
- `SMTP_USER=`
- `SMTP_PASS=`
- `MAIL_FROM=`
- `DEV_OUTBOX=` (development mailer only)
- `SEED_TIMEZONE=`

**GitHub Actions secret:** `FLY_API_TOKEN`, an app-scoped deploy token from fly.io/apps/masjid-pulse/tokens.

**Quality checks:** `npm run lint`, `npm run typecheck`, `npm run format:check`, `npm test`, and `BASE=http://localhost:3000 npm run smoke`. CI also builds both Android apps, runs the TV emulator suite, builds the iPhone app unsigned and checks Athan parity.

---

## 4. Core User Flow

1. A mosque admin opens `/admin/#/register`, registers the mosque with its timezone and confirms the email link.
2. In **Prayer times** the admin sets the location and calculation method, then chooses automatic times. Iqamah rules or manual iqamah edits sit on the same screen.
3. The TV opens `/tv/` and shows a 5-digit code. The admin enters it under **Devices** and pairs the TV.
4. The admin adds announcements, fundraising and slides, then presses **Publish to TVs**.
5. The server builds an atomic 14-day snapshot. The TV picks it up within about 30 seconds and shows the next prayer, the iqamah countdown, the Jumu'ah row, announcements and adhkar slides. It plays the Adhan once per prayer when audio is on.
6. Worshippers open `/phone/` (or the Android app) to see times, Qibla and alerts.

---

## 5. Current Status

### ✅ Working

- Server, API, roles, tenant isolation, atomic publish, pause and audit log, with unit and API tests.
- Admin PWA: registration, prayer settings, iqamah editor, announcements, slides, devices, TV status and emergency pause.
- TV display on Fly, including countdowns, Jumu'ah, announcement, fundraising and adhkar slides, and the Adhan audio files (Makkah Fajr and a regular Adhan).
- Android TV app and Android Salat Alert phone app. Alerts ring with the phone locked on a Samsung Galaxy A02, and the Isha trial button and battery settings shortcut are in the app.
- Flutter app in `mobile/`: on-device prayer calculator, mosque finder (`/api/public/mosques`) and public snapshot client (`/mosques/:id/snapshot`), exercised by the Athan parity job in CI.
- iPhone web page at `/phone/`: times, alerts while open, Qibla with the Turn on compass button.
- CI, automatic Fly deploys and the phone app release page.

### ⚠️ Defaults and test items

- Location falls back to Hargeisa (9.56122, 44.06693, Africa/Mogadishu) when the phone location is refused.
- Browsers play TV audio after one tap on the page. The test: open `/tv/?audio=on`, tap once, and watch the log at the next prayer time.
- The phone app plays a chosen Adhan file when the user picks an MP3 for a prayer. The test: copy an MP3 to the phone, choose it in the app and run the 2-minute Isha trial with the phone locked.
- Email goes to the server log until `SMTP_PASS` is set on Fly.
- A Malmö Fajr recording (CC BY 3.0, Wikimedia Commons) is an optional swap for the Fajr slot. Update `AUDIO-LICENSES.md` with it.

### ❌ Open gaps

- iPhone alarms with the phone locked: web pages do not ring in the background on iOS. The native route is TestFlight, which starts with an Apple Developer account.
- The phone screen stays dark when an alert rings. The sound plays. A full-screen intent would wake the screen.
- A TV Adhan test button and an admin volume control are not built.

---

## 6. Developer Priorities (Next Steps)

1. **Confirm the Adhan on a real TV.** Open `/tv/?audio=on`, tap once and confirm the sound at the next prayer. Add a preview button in the admin so a mosque can test audio any time.
2. **iPhone TestFlight.** With an Apple Developer account, create the app in App Store Connect, add the API key as GitHub secrets, and extend CI to sign and upload the Flutter build.
3. **Wake the screen on Android alerts.** Add a full-screen intent to the Salat Alert notification and test on the A02.
4. **Switch on real email.** Set `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` and `MAIL_FROM` on Fly with `fly secrets set`.
5. **TV feature review.** Compare `docs/MP-BLUEPRINT-v2.1-FULL.md` with the TV code and list what is built and what is next (events, Quran verse of the day and similar).
6. **Release signing.** Replace the debug-signed phone APK with a release keystore so updates install over older builds.

---

## 7. Key Files & Folder Notes

- `src/app.ts`, `src/server.ts`, `src/config.ts`: app setup and entry point
- `src/routes/`: auth, content, manage, prayer settings, prayer times, public and TV routes
- `src/services/`: prayers, snapshot (atomic publish), pairing, audit, mailer, tokens
- `src/shared/prayertimes.ts`, `src/shared/display.ts`: pure logic shared by the server and the TV
- `src/db/schema.ts`: SQL migrations
- `src/tv/` and `public/tv/`: TV display; `adhan-boot.js` plays the Adhan, audio files sit in `public/tv/audio/`
- `public/admin/`: admin PWA; `public/phone/`: iPhone and phone web page; `public/alerts/`: web alerts page
- `android-tv/app/`: Android TV app; `android-tv/mobile/`: Salat Alert phone app (`AlertScheduler.kt`, `NotificationHelper.kt`, `AdhanPlaybackService`)
- `mobile/`: Flutter iPhone app code (`lib/services/salat_alerts.dart`)
- `.github/workflows/ci.yml` and `deploy.yml`: CI, phone app release and Fly deploy
- `fly.toml`, `Dockerfile`: hosting
- `docs/`: blueprint v2.1, full app spec, implementation certificate and evidence
- `TEST-EVIDENCE.md`: recorded test runs

---

## 8. Access & Test Accounts

- **Collaborator access to set up:** GitHub (`Gorse-Hill/Masjid-Pulse`), Fly.io (app `masjid-pulse`), and the Lovable project "Masjid Community Pulse" if the web community app is in scope.
- **Test login:** the seeded demo account above works on a local database. The live site uses real registrations, so create a test mosque through `/admin/#/register`.
- **Secrets:** values for `JWT_SECRET`, `SMTP_PASS` and `FLY_API_TOKEN` are shared through the password manager.
