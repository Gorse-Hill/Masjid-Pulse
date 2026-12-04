import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_pulse_mobile/services/prayer_calculator.dart';

void main() {
  const hargeisa = CalcSettings(latitude: 9.56, longitude: 44.065);

  test('returns the six prayers in order through the day, each on a whole minute', () {
    final times = const PrayerCalculator(hargeisa).adhanUtc(2026, 11, 30);

    expect(times.keys.toList(), prayerKeys);
    final instants = prayerKeys.map((k) => times[k]!).toList();
    for (var i = 1; i < instants.length; i++) {
      expect(instants[i].isAfter(instants[i - 1]), isTrue, reason: '${prayerKeys[i]} after ${prayerKeys[i - 1]}');
    }
    for (final t in instants) {
      expect(t.isUtc, isTrue);
      expect(t.millisecondsSinceEpoch % 60000, 0);
    }
  });

  test('a later Asr madhab moves Asr later', () {
    final shafi = const PrayerCalculator(hargeisa).adhanUtc(2026, 11, 30)['asr']!;
    final hanafi = const PrayerCalculator(CalcSettings(latitude: 9.56, longitude: 44.065, madhab: 'hanafi'))
        .adhanUtc(2026, 11, 30)['asr']!;
    expect(hanafi.isAfter(shafi), isTrue);
  });

  test('an unknown method name is rejected', () {
    expect(
      () => const PrayerCalculator(CalcSettings(latitude: 9.56, longitude: 44.065, method: 'Nope'))
          .adhanUtc(2026, 11, 30),
      throwsArgumentError,
    );
  });
}
