// Athan parity gate: the on-device calculator against adhan-js, minute for minute.
//
// The fixture comes from the server's own code path (scripts/parity-fixture.ts):
//   npm run parity:fixture
// It holds 12 locations in 8 time zones, every day of 2026. For each prayer the test compares
//   1. the UTC minute (the calculation itself), and
//   2. the local minute in the mosque's time zone (what the phone schedules and the TV shows),
//      which exercises daylight-saving days.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_pulse_mobile/services/prayer_calculator.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

String _ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _hms(DateTime d) {
  final u = d.toUtc();
  return '${u.hour.toString().padLeft(2, '0')}:${u.minute.toString().padLeft(2, '0')}:'
      '${u.second.toString().padLeft(2, '0')}';
}

void main() {
  final file = File('test/fixtures/parity.json');
  if (!file.existsSync()) {
    test('parity fixture is present', () {
      fail('test/fixtures/parity.json is missing. Run "npm run parity:fixture" at the repository root.');
    });
    return;
  }

  tzdata.initializeTimeZones();
  final fixture = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final year = fixture['year'] as int;
  final keys = (fixture['keys'] as List).cast<String>();
  final locations = (fixture['locations'] as List).cast<Map<String, dynamic>>();

  test('fixture lists 12 locations in 8 time zones', () {
    expect(locations, hasLength(12));
    expect(locations.map((l) => l['timezone']).toSet(), hasLength(8));
    expect(keys, prayerKeys);
  });

  for (final loc in locations) {
    test('${loc['name']} matches adhan-js on every day of $year', () {
      final calculator = PrayerCalculator(CalcSettings(
        latitude: (loc['latitude'] as num).toDouble(),
        longitude: (loc['longitude'] as num).toDouble(),
        method: loc['method'] as String,
        madhab: loc['madhab'] as String,
        highLatitudeRule: loc['highLatitudeRule'] as String,
      ));
      final zone = tz.getLocation(loc['timezone'] as String);
      final days = loc['days'] as List;
      final mismatches = <String>[];

      for (var i = 0; i < days.length; i++) {
        final date = DateTime.utc(year, 1, 1 + i);
        final expected = (days[i] as List?)?.cast<num>();
        if (expected == null) {
          mismatches.add('${_ymd(date)} the server could not compute this day');
          continue;
        }
        final Map<String, DateTime> actual;
        final Map<String, DateTime> exact;
        try {
          actual = calculator.adhanUtc(date.year, date.month, date.day);
          exact = calculator.adhanExactUtc(date.year, date.month, date.day);
        } catch (e) {
          mismatches.add('${_ymd(date)} adhan-dart could not compute this day ($e)');
          continue;
        }
        for (var k = 0; k < keys.length; k++) {
          final utcMinute = actual[keys[k]]!.millisecondsSinceEpoch ~/ 60000;
          final expectedUtc = expected[k * 2].toInt();
          if (utcMinute != expectedUtc) {
            mismatches.add('${_ymd(date)} ${keys[k]} UTC: dart $utcMinute, js $expectedUtc, '
                'dart exact ${_hms(exact[keys[k]]!)}');
            continue;
          }
          final local = tz.TZDateTime.fromMillisecondsSinceEpoch(zone, utcMinute * 60000);
          final dayShift = DateTime.utc(local.year, local.month, local.day).difference(date).inDays;
          final localMinutes = dayShift * 1440 + local.hour * 60 + local.minute;
          final expectedLocal = expected[k * 2 + 1].toInt();
          if (localMinutes != expectedLocal) {
            mismatches.add('${_ymd(date)} ${keys[k]} local: dart $localMinutes, js $expectedLocal');
          }
        }
      }

      if (mismatches.isNotEmpty) {
        // Print every mismatch so CI logs show the exact prayer/day/delta.
        print('=== ${mismatches.length} mismatches for ${loc['name']} ===');
        for (final m in mismatches) {
          print(m);
        }
      }
      expect(
        mismatches,
        isEmpty,
        reason: '${mismatches.length} mismatches for ${loc['name']}. See printed list above.',
      );
    });
  }
}
