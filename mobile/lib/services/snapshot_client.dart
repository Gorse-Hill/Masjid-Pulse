import 'package:http/http.dart' as http;
import 'dart:convert';
import '../data/models/display_snapshot.dart';
import 'api_config.dart';

class SnapshotClient {
  final String baseUrl;
  final http.Client _http;

  /// Base URL comes from `--dart-define=MP_API_BASE_URL` (see api_config.dart).
  SnapshotClient({String? baseUrl, http.Client? httpClient})
      : baseUrl = baseUrl ?? apiBaseUrl,
        _http = httpClient ?? http.Client();

  /// Fetches the published snapshot for a mosque by numeric ID.
  /// Returns null when the server replies `{unchanged: true}`.
  Future<DisplaySnapshot?> fetchSnapshot(String mosqueId, {int? currentVersion}) async {
    final uri = Uri.parse('$baseUrl/api/public/mosques/$mosqueId/snapshot').replace(
      queryParameters: currentVersion != null ? {'version': currentVersion.toString()} : null,
    );

    final res = await _http.get(uri, headers: {'Accept': 'application/json'});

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
