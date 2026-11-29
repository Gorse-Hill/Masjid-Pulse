// Placeholder for DisplaySnapshot model
class DisplaySnapshot {
  final String mosqueName;
  final List<PrayerTime> prayers;

  DisplaySnapshot({required this.mosqueName, required this.prayers});

  factory DisplaySnapshot.fromJson(Map<String, dynamic> json) {
    return DisplaySnapshot(
      mosqueName: json['mosqueName'] ?? '',
      prayers: (json['prayers'] as List? ?? [])
          .map((p) => PrayerTime.fromJson(p))
          .toList(),
    );
  }
}

class PrayerTime {
  final String name;
  final DateTime adhan;
  final DateTime? iqamah;

  PrayerTime({required this.name, required this.adhan, this.iqamah});

  factory PrayerTime.fromJson(Map<String, dynamic> json) {
    return PrayerTime(
      name: json['name'] ?? '',
      adhan: DateTime.parse(json['adhan']),
      iqamah: json['iqamah'] != null ? DateTime.parse(json['iqamah']) : null,
    );
  }
}
