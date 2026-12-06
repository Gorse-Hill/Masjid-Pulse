# Remaining Setup (External Accounts & Secrets)

These four items require accounts, secrets or physical hardware that cannot be completed from code alone. Everything else is ready.

## 1. iPhone TestFlight

Requires an Apple Developer Program account ($99/year).

Once you have the account:

1. Create the app in App Store Connect (bundle ID matching `mobile/ios/Runner/Info.plist`).
2. Generate an App Store Connect API key (Issuer ID, Key ID, .p8 file).
3. Add these GitHub repository secrets:
   - `APP_STORE_CONNECT_API_KEY_ID`
   - `APP_STORE_CONNECT_ISSUER_ID`
   - `APP_STORE_CONNECT_API_KEY` (base64 of the .p8)
4. Extend `.github/workflows/ci.yml` (or add a new workflow) with a job that:
   - Runs `flutter build ipa --export-method=app-store`
   - Uploads with `xcrun altool` or the App Store Connect API
5. Invite testers in TestFlight.

The Flutter project already builds unsigned in CI. Signing and upload are the only missing pieces.

## 2. Real SMTP on Fly

Email currently goes to the server log. To send real mail:

```bash
fly secrets set \
  SMTP_HOST=smtp.gmail.com \
  SMTP_PORT=587 \
  SMTP_USER=your-account@gmail.com \
  SMTP_PASS=your-app-password \
  MAIL_FROM="Masjid Pulse <your-account@gmail.com>" \
  --app masjid-pulse
```

Use a Gmail App Password (not the regular password). After setting, restart the machine:

```bash
fly machine restart --app masjid-pulse
```

New registrations will then receive the confirmation email.

## 3. Release keystore for the phone APK

The current `salat-alert.apk` is debug-signed. To allow updates over older installs:

1. Generate a keystore (keep the password and file private):

```bash
keytool -genkeypair -v \
  -keystore salat-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias salat
```

2. Store the keystore and passwords in a password manager. Do not commit the .jks file.
3. In `android-tv/mobile/build.gradle` (or the signing config), reference the keystore via environment variables or a `keystore.properties` file that is gitignored.
4. Update the CI phone-release job to use the release signing config and the secrets `SALAT_KEYSTORE_BASE64`, `SALAT_KEY_ALIAS`, `SALAT_KEY_PASSWORD`, `SALAT_STORE_PASSWORD`.

Until this is done, each new APK from the `phone-latest` release requires a fresh install.

## 4. Final physical confirmation of TV Adhan

Code is ready. On a real TV (or any browser pointed at the TV URL):

1. Open the admin → Today → TV status.
2. Click **Test Adhan on TV**.
3. The TV display opens with `?audio=on&preview=1` and plays the Fajr Adhan once.
4. Confirm sound comes from the TV speakers.
5. For the real next-prayer path: open `/tv/?audio=on`, tap once on the page, and wait for the next prayer time. The log will show the play event.

No further code changes are required for this confirmation.

---

When the Apple account, SMTP credentials or release keystore are available, the remaining work is configuration only.
