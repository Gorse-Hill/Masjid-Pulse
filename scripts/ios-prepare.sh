#!/usr/bin/env bash
# Generates the iOS project for the Flutter app and sets what Salat Alert needs on iPhone:
# the notification delegate (so alerts also show while the app is open) and the location text.
# Run from the repo root on a Mac. Safe to run twice.
set -euo pipefail
cd "$(dirname "$0")/../mobile"

flutter create --platforms=ios --org com.masjidpulse --project-name masjid_pulse_mobile . >/dev/null

APPDELEGATE=ios/Runner/AppDelegate.swift
if ! grep -q "UNUserNotificationCenter" "$APPDELEGATE"; then
  # Insert the delegate line right after the first "GeneratedPluginRegistrant.register" call.
  sed -i.bak '/GeneratedPluginRegistrant.register/a\
    if #available(iOS 10.0, *) {\
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate\
    }
' "$APPDELEGATE"
  rm -f "$APPDELEGATE.bak"
fi

PLIST=ios/Runner/Info.plist
/usr/libexec/PlistBuddy -c "Delete :NSLocationWhenInUseUsageDescription" "$PLIST" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :NSLocationWhenInUseUsageDescription string Masjid Pulse uses your location once to calculate prayer times on this phone. It is never sent anywhere." "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Salat Alert" "$PLIST" 2>/dev/null || \
  /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string Salat Alert" "$PLIST"
