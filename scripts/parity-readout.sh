#!/usr/bin/env bash
set -o pipefail
flutter test test/parity_test.dart 2>&1 | tee /tmp/parity.log
status=${PIPESTATUS[0]}
if [ "$status" -ne 0 ]; then
  summary=$(grep -E '=== [0-9]+ mismatches for|[0-9]{4}-[0-9]{2}-[0-9]{2} (fajr|sunrise|dhuhr|asr|maghrib|isha|the server|adhan-dart)' /tmp/parity.log | sed -E 's/^.*(=== [0-9]+ mismatches for)/\1/; s/^.*([0-9]{4}-[0-9]{2}-[0-9]{2} )/\1/' | awk '/^===/ {n=0; print; next} {n++; if (n<=6) print}' | head -80 | paste -sd '|' -)
  echo "::error title=Parity mismatches (first 6 per location)::${summary}"
fi
exit "$status"
