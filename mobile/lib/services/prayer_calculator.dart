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

  /// Adhan instants (UTC) for a local calendar date at the mosque, keyed by [prayerKeys]. The library
  /// rounds each time to the minute with the method's own rounding, the way adhan-js does.
  Map<String, DateTime> adhanUtc(int year, int month, int day) {
    final coordinates = Coordinates(settings.latitude, settings.longitude);
    final times = PrayerTimes(
      coordinates: coordinates,
      // Only the calendar date is read; UTC keeps the phone's own time zone out of it.
      date: DateTime.utc(year, month, day),
      calculationParameters: _parameters(coordinates),
    );
    return {
      'fajr': times.fajr,
      'sunrise': times.sunrise,
      'dhuhr': times.dhuhr,
      'asr': times.asr,
      'maghrib': times.maghrib,
      'isha': times.isha,
    };
  }
}
