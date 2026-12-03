import 'package:adhan_dart/adhan_dart.dart';

/// Prayer keys in the order the server publishes them.
const List<String> prayerKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// Where and how a mosque calculates its times. The method, madhab and high-latitude values use the
/// same names as the server settings (CalcMethodKey, madhab, HighLatRuleKey).
class CalcSettings {
  const CalcSettings({
    required this.latitude,
    required this.longitude,
    this.method = 'MWL',
    this.madhab = 'shafi',
    this.highLatitudeRule = 'auto',
  });

  final double latitude;
  final double longitude;
  final String method;
  final String madhab;
  final String highLatitudeRule;
}

/// On-device prayer calculation for the Athan scheduler. It mirrors src/shared/prayertimes.ts on the
/// server (same method, madhab, high-latitude rule and Aqrab Yaum polar resolution) so the phone can
/// schedule alerts with no network. test/parity_test.dart measures the match against adhan-js.
class PrayerCalculator {
  const PrayerCalculator(this.settings);

  final CalcSettings settings;

  static CalculationParameters _methodFor(String key) {
    switch (key) {
      case 'MWL':
        return CalculationMethodParameters.muslimWorldLeague();
      case 'ISNA':
      case 'NorthAmerica':
        return CalculationMethodParameters.northAmerica();
      case 'Egyptian':
        return CalculationMethodParameters.egyptian();
      case 'UmmAlQura':
        return CalculationMethodParameters.ummAlQura();
      case 'Karachi':
        return CalculationMethodParameters.karachi();
      case 'Dubai':
        return CalculationMethodParameters.dubai();
      case 'Qatar':
        return CalculationMethodParameters.qatar();
      case 'Kuwait':
        return CalculationMethodParameters.kuwait();
      case 'Singapore':
        return CalculationMethodParameters.singapore();
      case 'Turkey':
        return CalculationMethodParameters.turkiye();
      case 'Tehran':
        return CalculationMethodParameters.tehran();
      case 'MoonsightingCommittee':
        return CalculationMethodParameters.moonsightingCommittee();
    }
    throw ArgumentError.value(key, 'method', 'Unknown calculation method');
  }

  CalculationParameters _parameters(Coordinates coordinates) {
    final params = _methodFor(settings.method);
    params.madhab = settings.madhab == 'hanafi' ? Madhab.hanafi : Madhab.shafi;
    switch (settings.highLatitudeRule) {
      case 'middleofthenight':
        params.highLatitudeRule = HighLatitudeRule.middleOfTheNight;
      case 'seventhofthenight':
        params.highLatitudeRule = HighLatitudeRule.seventhOfTheNight;
      case 'twilightangle':
        params.highLatitudeRule = HighLatitudeRule.twilightAngle;
      case 'auto':
        params.highLatitudeRule = HighLatitudeRule.recommended(coordinates);
      default:
        throw ArgumentError.value(settings.highLatitudeRule, 'highLatitudeRule', 'Unknown rule');
    }
    // Inside the polar circle use the closest day on which the times can be computed (as the server does).
    params.polarCircleResolution = PolarCircleResolution.aqrabYaum;
    return params;
  }

  /// Night portion used by the middle-of-the-night and seventh-of-the-night rules, as in adhan-js.
  double? _nightPortion(CalculationParameters params) {
    if (settings.method == 'MoonsightingCommittee') return null;
    final rule = params.highLatitudeRule;
    if (rule == HighLatitudeRule.seventhOfTheNight) return 1 / 7;
    if (rule == HighLatitudeRule.middleOfTheNight) return 0.5;
    return null;
  }

  /// Adhan instants (UTC) at whole-second precision for a local calendar date at the mosque, keyed by
  /// [prayerKeys]. adhan-dart rounds the night fraction to the nearest second; adhan-js drops the
  /// fraction below the second (Fajr: seconds up, Isha: seconds down). Where the high-latitude night
  /// fraction decides Fajr or Isha, the value is set to the adhan-js second.
  Map<String, DateTime> adhanExactUtc(int year, int month, int day) {
    final coordinates = Coordinates(settings.latitude, settings.longitude);
    final params = _parameters(coordinates);
    final today = PrayerTimes(
      coordinates: coordinates,
      // Only the calendar date is read; UTC keeps the phone's own time zone out of it.
      date: DateTime.utc(year, month, day),
      calculationParameters: params,
      precision: true,
    );
    var fajr = today.fajr;
    var isha = today.isha;
    final portion = _nightPortion(params);
    if (portion != null) {
      final tomorrow = PrayerTimes(
        coordinates: coordinates,
        date: DateTime.utc(year, month, day + 1),
        calculationParameters: params,
        precision: true,
      );
      final night = tomorrow.sunrise.difference(today.sunset).inSeconds;
      final fraction = portion * night;
      final dartFajr = today.sunrise.subtract(Duration(seconds: fraction.round()));
      if (fajr.isAtSameMomentAs(dartFajr)) {
        fajr = today.sunrise.subtract(Duration(seconds: fraction.ceil()));
      }
      final dartIsha = today.sunset.add(Duration(seconds: fraction.round()));
      if (isha.isAtSameMomentAs(dartIsha)) {
        isha = today.sunset.add(Duration(seconds: fraction.floor()));
      }
    }
    return {
      'fajr': fajr,
      'sunrise': today.sunrise,
      'dhuhr': today.dhuhr,
      'asr': today.asr,
      'maghrib': today.maghrib,
      'isha': isha,
    };
  }

  /// Rounds to the minute the way adhan-js does: whole seconds first, then Math.round (half up) or
  /// Math.ceil for the methods that round up.
  static DateTime _roundToMinute(DateTime time, Rounding? rounding) {
    if (rounding == Rounding.none) return time;
    final seconds = time.toUtc().millisecondsSinceEpoch ~/ 1000;
    final minutes = rounding == Rounding.up ? (seconds + 59) ~/ 60 : (seconds + 30) ~/ 60;
    return DateTime.fromMillisecondsSinceEpoch(minutes * 60000, isUtc: true);
  }

  /// Adhan instants (UTC) for a local calendar date at the mosque, keyed by [prayerKeys], rounded to
  /// the minute with the method's own rounding, the way adhan-js does.
  Map<String, DateTime> adhanUtc(int year, int month, int day) {
    final coordinates = Coordinates(settings.latitude, settings.longitude);
    final rounding = _parameters(coordinates).rounding;
    final exact = adhanExactUtc(year, month, day);
    return {for (final entry in exact.entries) entry.key: _roundToMinute(entry.value, rounding)};
  }
}
