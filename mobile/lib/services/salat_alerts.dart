import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'prayer_calculator.dart';

/// The five prayers that can have an alert (sunrise has none).
const List<String> alertPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

const Map<String, String> prayerLabels = {
  'fajr': 'Fajr',
  'dhuhr': 'Dhuhr',
  'asr': 'Asr',
  'maghrib': 'Maghrib',
  'isha': 'Isha',
};

/// What the person chose on the Salat Alert screen. Stored on the phone only.
class SalatPrefs {
  const SalatPrefs({
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.method,
    required this.madhab,
    required this.enabled,
    required this.silent,
  });

  factory SalatPrefs.defaults() => const SalatPrefs(
        city: 'Mogadishu',
        latitude: 2.0469,
        longitude: 45.3182,
        timezone: 'Africa/Mogadishu',
        method: 'MWL',
        madhab: 'shafi',
        enabled: {'fajr': true, 'dhuhr': true, 'asr': true, 'maghrib': true, 'isha': true},
        silent: false,
      );

  factory SalatPrefs.fromMap(Map<dynamic, dynamic> m) {
    final d = SalatPrefs.defaults();
    final on = (m['enabled'] as Map?)?.map((k, v) => MapEntry('$k', v == true)) ?? d.enabled;
    return SalatPrefs(
      city: (m['city'] as String?) ?? d.city,
      latitude: (m['latitude'] as num?)?.toDouble() ?? d.latitude,
      longitude: (m['longitude'] as num?)?.toDouble() ?? d.longitude,
      timezone: (m['timezone'] as String?) ?? d.timezone,
      method: (m['method'] as String?) ?? d.method,
      madhab: (m['madhab'] as String?) ?? d.madhab,
      enabled: on,
      silent: m['silent'] == true,
    );
  }

  final String city;
  final double latitude;
  final double longitude;
  final String timezone;
  final String method;
  final String madhab;
  final Map<String, bool> enabled;
  final bool silent;

  Map<String, dynamic> toMap() => {
        'city': city,
        'latitude': latitude,
        'longitude': longitude,
        'timezone': timezone,
        'method': method,
        'madhab': madhab,
        'enabled': enabled,
        'silent': silent,
      };
}

/// One alert on the schedule.
class PlannedAlert {
  const PlannedAlert(this.prayer, this.at);
  final String prayer;
  final tz.TZDateTime at;
}

/// iOS keeps at most 64 pending local notifications, so the plan is cut to this many.
const int maxPendingAlerts = 60;

/// Builds the alert list for the next days from [now]. Pure: no plugin calls, so tests can run it.
/// Prayer times come from the same on-device calculator the Android app and the TV use.
List<PlannedAlert> planAlerts(SalatPrefs prefs, tz.TZDateTime now, {int days = 14}) {
  final location = now.location;
  final calc = PrayerCalculator(CalcSettings(
    latitude: prefs.latitude,
    longitude: prefs.longitude,
    method: prefs.method,
    madhab: prefs.madhab,
  ));
  final planned = <PlannedAlert>[];
  for (var i = 0; i < days; i++) {
    final day = tz.TZDateTime(location, now.year, now.month, now.day + i);
    final times = calc.adhanUtc(day.year, day.month, day.day);
    for (final key in alertPrayers) {
      if (prefs.enabled[key] != true) continue;
      final utc = times[key]!;
      final at = tz.TZDateTime.from(utc, location);
      if (at.isAfter(now)) planned.add(PlannedAlert(key, at));
    }
  }
  planned.sort((a, b) => a.at.compareTo(b.at));
  return planned.length > maxPendingAlerts ? planned.sublist(0, maxPendingAlerts) : planned;
}

/// The next alert after [now], or null when none is planned.
PlannedAlert? nextAlert(List<PlannedAlert> plan) => plan.isEmpty ? null : plan.first;

class SalatAlerts {
  SalatAlerts({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      // Permission is asked by requestPermission(), when the person taps the button.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings);
    _ready = true;
  }

  /// Asks iOS for notification permission. Returns true when alerts are allowed.
  Future<bool> requestPermission() async {
    await init();
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return (await ios.requestPermissions(alert: true, sound: true)) ?? false;
    }
    final android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return (await android?.requestNotificationsPermission()) ?? true;
  }

  NotificationDetails _details(bool silent) => NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: !silent,
          presentBanner: true,
          presentList: true,
        ),
        android: AndroidNotificationDetails(
          silent ? 'salat_silent' : 'salat_sound',
          silent ? 'Silent prayer alerts' : 'Prayer alerts with sound',
          importance: Importance.high,
          priority: Priority.high,
          playSound: !silent,
        ),
      );

  /// Replaces every pending alert with a fresh plan. Run this each time the app opens.
  Future<List<PlannedAlert>> schedule(SalatPrefs prefs) async {
    await init();
    final location = tz.getLocation(prefs.timezone);
    final plan = planAlerts(prefs, tz.TZDateTime.now(location));
    await _plugin.cancelAll();
    for (var i = 0; i < plan.length; i++) {
      final a = plan[i];
      await _plugin.zonedSchedule(
        i + 1,
        '${prayerLabels[a.prayer]} time',
        'It is time for ${prayerLabels[a.prayer]} in ${prefs.city}.',
        a.at,
        _details(prefs.silent),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
    return plan;
  }

  Future<void> sendTest(bool silent) async {
    await init();
    await _plugin.show(0, 'Salat Alert test', 'Alerts are working on this phone.', _details(silent));
  }
}
