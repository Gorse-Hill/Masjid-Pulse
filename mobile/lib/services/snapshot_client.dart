import 'package:http/http.dart' as http;
import 'dart:convert';
import '../data/models/display_snapshot.dart';

class SnapshotClient {
  final String baseUrl;

  SnapshotClient({this.baseUrl = 'http://192.168.8.4:3000'});

  Future<DisplaySnapshot> fetchSnapshot(String slug) async {
    final res = await http.get(Uri.parse('$baseUrl/api/snapshot/$slug'));
    if (res.statusCode != 200) {
      throw Exception('Failed to load snapshot');
    }
    return DisplaySnapshot.fromJson(jsonDecode(res.body));
  }
}
