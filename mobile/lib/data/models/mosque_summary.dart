/// One mosque from the public directory search.
class MosqueSummary {
  const MosqueSummary({
    required this.id,
    required this.name,
    this.city,
    required this.timezone,
    required this.latitude,
    required this.longitude,
    this.distanceKm,
  });

  final int id;
  final String name;
  final String? city;
  final String timezone;
  final double latitude;
  final double longitude;
  final double? distanceKm;

  String get distanceLabel {
    if (distanceKm == null) return '';
    if (distanceKm! < 1) return '${(distanceKm! * 1000).round()} m';
    return '${distanceKm!.toStringAsFixed(1)} km';
  }

  factory MosqueSummary.fromJson(Map<String, dynamic> json) {
    return MosqueSummary(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      city: json['city'] as String?,
      timezone: json['timezone'] as String? ?? 'UTC',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    );
  }
}
