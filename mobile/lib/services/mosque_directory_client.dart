import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/models/mosque_summary.dart';
import 'api_config.dart';

class DirectoryException implements Exception {
  DirectoryException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Mosque finder: mosques near a position, or by name or city.
class MosqueDirectoryClient {
  MosqueDirectoryClient({String? baseUrl, http.Client? httpClient})
      : baseUrl = baseUrl ?? apiBaseUrl,
        _http = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  Future<List<MosqueSummary>> search({
    double? lat,
    double? lng,
    String? query,
    double radiusKm = 25,
    int limit = 20,
  }) async {
    final params = <String, String>{
      if (lat != null && lng != null) 'lat': '$lat',
      if (lat != null && lng != null) 'lng': '$lng',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      'radius_km': '$radiusKm',
      'limit': '$limit',
    };
    final uri = Uri.parse('$baseUrl/api/public/mosques').replace(queryParameters: params);
    final res = await _http.get(uri, headers: {'Accept': 'application/json'});
    if (res.statusCode != 200) {
      throw DirectoryException(_errorMessage(res), statusCode: res.statusCode);
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return (body['mosques'] as List)
        .map((m) => MosqueSummary.fromJson(m as Map<String, dynamic>))
        .toList();
  }

  String _errorMessage(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic> && body['error'] is String) return body['error'] as String;
    } catch (_) {
      // Body is not JSON; use the generic message.
    }
    return 'Search failed (${res.statusCode})';
  }
}
