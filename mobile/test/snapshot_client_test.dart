import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:masjid_pulse_mobile/services/snapshot_client.dart';

Map<String, dynamic> _snapshot() => {
      'version': 2,
      'publishedAt': '2026-11-30T05:00:00.000Z',
      'paused': false,
      'mosque': {'id': 7, 'name': 'Test Mosque', 'city': null, 'timezone': 'UTC'},
      'days': [
        {
          'date': '2026-11-30',
          'prayers': [
            {'key': 'fajr', 'name': 'Fajr', 'adhan': '05:00', 'iqamah': '05:30'},
            {'key': 'dhuhr', 'name': 'Dhuhr', 'adhan': '12:30', 'iqamah': null},
          ],
        },
      ],
      'jummah': [],
      'announcements': [],
    };

void main() {
  test('reads the public snapshot route and parses the payload', () async {
    late Uri requested;
    final client = SnapshotClient(
      baseUrl: 'https://pulse.test',
      httpClient: MockClient((request) async {
        requested = request.url;
        return http.Response(jsonEncode(_snapshot()), 200);
      }),
    );

    final snapshot = await client.fetchSnapshot('7');

    expect(requested.toString(), 'https://pulse.test/api/public/mosques/7/snapshot');
    expect(snapshot!.version, 2);
    expect(snapshot.mosque.name, 'Test Mosque');
    expect(snapshot.days.single.prayers.first.iqamah, '05:30');
    expect(snapshot.days.single.prayers.last.iqamah, isNull);
  });

  test('sends the cached version and returns null when the server answers unchanged', () async {
    late Uri requested;
    final client = SnapshotClient(
      baseUrl: 'https://pulse.test',
      httpClient: MockClient((request) async {
        requested = request.url;
        return http.Response(jsonEncode({'unchanged': true, 'version': 2, 'paused': false}), 200);
      }),
    );

    final snapshot = await client.fetchSnapshot('7', currentVersion: 2);

    expect(requested.query, 'version=2');
    expect(snapshot, isNull);
  });

  test('reports a mosque that has no published snapshot', () async {
    final client = SnapshotClient(
      baseUrl: 'https://pulse.test',
      httpClient: MockClient((request) async => http.Response('{"error":"x"}', 404)),
    );

    await expectLater(client.fetchSnapshot('7'), throwsA(isA<Exception>()));
  });
}
