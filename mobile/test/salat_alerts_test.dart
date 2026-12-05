import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:masjid_pulse_mobile/services/salat_alerts.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final mogadishu = () => tz.getLocation('Africa/Mogadishu');

  test('plans five alerts a day in the future, in order', () {
    final now = tz.TZDateTime(mogadishu(), 2026, 12, 4, 0, 0);
    final plan = planAlerts(SalatPrefs.defaults(), now, days: 2);
    expect(plan.length, 10);
    for (var i = 1; i < plan.length; i++) {
      expect(plan[i].at.isAfter(plan[i - 1].at), isTrue);
    }
    expect(plan.first.prayer, 'fajr');
  });

  test('skips prayers that already passed today', () {
    final now = tz.TZDateTime(mogadishu(), 2026, 12, 4, 21, 0);
    final plan = planAlerts(SalatPrefs.defaults(), now, days: 1);
    expect(plan, isEmpty);
  });

  test('leaves out prayers that are switched off', () {
    final prefs = SalatPrefs.fromMap({
      ...SalatPrefs.defaults().toMap(),
      'enabled': {'fajr': true, 'dhuhr': false, 'asr': false, 'maghrib': false, 'isha': false},
    });
    final now = tz.TZDateTime(mogadishu(), 2026, 12, 4, 0, 0);
    final plan = planAlerts(prefs, now, days: 3);
    expect(plan.map((a) => a.prayer).toSet(), {'fajr'});
    expect(plan.length, 3);
  });

  test('stays within the iOS limit of pending notifications', () {
    final now = tz.TZDateTime(mogadishu(), 2026, 12, 4, 0, 0);
    final plan = planAlerts(SalatPrefs.defaults(), now, days: 30);
    expect(plan.length, maxPendingAlerts);
  });

  test('Mogadishu Dhuhr falls around midday local time', () {
    final now = tz.TZDateTime(mogadishu(), 2026, 12, 4, 0, 0);
    final dhuhr = planAlerts(SalatPrefs.defaults(), now, days: 1).firstWhere((a) => a.prayer == 'dhuhr');
    expect(dhuhr.at.hour, inInclusiveRange(11, 12));
  });

  test('prefs survive a round trip and fall back to defaults', () {
    final back = SalatPrefs.fromMap(SalatPrefs.defaults().toMap());
    expect(back.timezone, 'Africa/Mogadishu');
    expect(SalatPrefs.fromMap({}).method, 'MWL');
  });
}
