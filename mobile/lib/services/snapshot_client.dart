import 'package:http/http.dart' as http;
import 'dart:convert';
import '../data/models/display_snapshot.dart';

class SnapshotClient {
  final String baseUrl;

  /// Base URL comes from `--dart-define=MP_API_BASE_URL`.
  /// Falls back to localhost for local development only.
  SnapshotClient({
    String? baseUrl,
  }) : baseUrl = baseUrl ??
            const String.fromEnvironment(
              'MP_API_BASE_URL',
              defaultValue: 'http://localhost:3000',
            );

  /// Fetches the published snapshot for a mosque by numeric ID.
  /// Returns null when the server replies `{unchanged: true}`.
  Future<DisplaySnapshot?> fetchSnapshot(String mosqueId, {int? currentVersion}) async {
    final uri = Uri.parse('$baseUrl/api/public/mosques/$mosqueId/snapshot').replace(
      queryParameters: currentVersion != null ? {'version': currentVersion.toString()} : null,
    );

    final res = await http.get(uri, headers: {'Accept': 'application/json'});

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['unchanged'] == true) return null;
      return DisplaySnapshot.fromJson(data);
    }
    if (res.statusCode == 404) {
      throw Exception('Mosque or snapshot not found');
    }
    throw Exception('Failed to load snapshot (${res.statusCode})');
  }
}
