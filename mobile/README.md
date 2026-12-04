# Masjid Pulse Mobile (Flutter)

Phase 1 worshipper app — salat alerts from DisplaySnapshot.

## Quick start

```bash
flutter create masjid_pulse_mobile
cd masjid_pulse_mobile
# Copy the files from this folder into the new project
flutter pub get
flutter run
```

## Structure

- `lib/main.dart` — entry point
- `lib/app.dart` — MaterialApp
- `lib/features/home/home_screen.dart` — select mosque + enable alerts
- `lib/data/models/display_snapshot.dart` — snapshot model
- `lib/services/snapshot_client.dart` — fetches snapshot

## Next

- Wire `flutter_local_notifications` for real scheduling
- Add Hive cache for offline
- Add Qibla screen
