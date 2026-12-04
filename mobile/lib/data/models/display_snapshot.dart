// Public DisplaySnapshot shape returned by GET /api/public/mosques/:id/snapshot

class DisplaySnapshot {
  final int version;
  final String publishedAt;
  final bool paused;
  final MosqueInfo mosque;
  final List<SnapshotDay> days;
  final List<SnapshotJummah> jummah;
  final List<SnapshotAnnouncement> announcements;

  DisplaySnapshot({
    required this.version,
    required this.publishedAt,
    required this.paused,
    required this.mosque,
    required this.days,
    required this.jummah,
    required this.announcements,
  });

  factory DisplaySnapshot.fromJson(Map<String, dynamic> json) {
    return DisplaySnapshot(
      version: json['version'] as int? ?? 0,
      publishedAt: json['publishedAt'] as String? ?? '',
      paused: json['paused'] as bool? ?? false,
      mosque: MosqueInfo.fromJson(json['mosque'] as Map<String, dynamic>? ?? {}),
      days: (json['days'] as List? ?? [])
          .map((d) => SnapshotDay.fromJson(d as Map<String, dynamic>))
          .toList(),
      jummah: (json['jummah'] as List? ?? [])
          .map((j) => SnapshotJummah.fromJson(j as Map<String, dynamic>))
          .toList(),
      announcements: (json['announcements'] as List? ?? [])
          .map((a) => SnapshotAnnouncement.fromJson(a as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MosqueInfo {
  final int id;
  final String name;
  final String? city;
  final String timezone;

  MosqueInfo({required this.id, required this.name, this.city, required this.timezone});

  factory MosqueInfo.fromJson(Map<String, dynamic> json) => MosqueInfo(
        id: json['id'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        city: json['city'] as String?,
        timezone: json['timezone'] as String? ?? 'UTC',
      );
}

class SnapshotDay {
  final String date;
  final List<SnapshotPrayer> prayers;

  SnapshotDay({required this.date, required this.prayers});

  factory SnapshotDay.fromJson(Map<String, dynamic> json) => SnapshotDay(
        date: json['date'] as String? ?? '',
        prayers: (json['prayers'] as List? ?? [])
            .map((p) => SnapshotPrayer.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}

class SnapshotPrayer {
  final String key;
  final String name;
  final String adhan;
  final String? iqamah;

  SnapshotPrayer({required this.key, required this.name, required this.adhan, this.iqamah});

  factory SnapshotPrayer.fromJson(Map<String, dynamic> json) => SnapshotPrayer(
        key: json['key'] as String? ?? '',
        name: json['name'] as String? ?? '',
        adhan: json['adhan'] as String? ?? '',
        iqamah: json['iqamah'] as String?,
      );
}

class SnapshotJummah {
  final String label;
  final String khutbah;
  final String iqamah;
  final String? language;

  SnapshotJummah({required this.label, required this.khutbah, required this.iqamah, this.language});

  factory SnapshotJummah.fromJson(Map<String, dynamic> json) => SnapshotJummah(
        label: json['label'] as String? ?? '',
        khutbah: json['khutbah'] as String? ?? '',
        iqamah: json['iqamah'] as String? ?? '',
        language: json['language'] as String?,
      );
}

class SnapshotAnnouncement {
  final int id;
  final String title;
  final String body;
  final String startDate;
  final String endDate;

  SnapshotAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.startDate,
    required this.endDate,
  });

  factory SnapshotAnnouncement.fromJson(Map<String, dynamic> json) => SnapshotAnnouncement(
        id: json['id'] as int? ?? 0,
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        startDate: json['startDate'] as String? ?? '',
        endDate: json['endDate'] as String? ?? '',
      );
}
