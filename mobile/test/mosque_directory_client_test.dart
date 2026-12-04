import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:masjid_pulse_mobile/services/mosque_directory_client.dart';

const _body = {
  'mosques': [
    {
      'id': 3,
      'name': 'Al-Iimaan',
      'city': 'Hargeisa',
      'timezone': 'Africa/Mogadishu',
      'latitude': 9.56,
      'longitude': 44.065,
      'distanceKm': 0.42,
    },
    {
      'id': 5,
      'name': 'Sahal Masjid',
      'city': null,
      'timezone': 'Africa/Mogadishu',
      'latitude': 9.587,
      'longitude': 44.065,
      'distanceKm': 3.02,
    },
  ],
};

void main() {
  test('sends position, radius and limit to the finder route and parses the list', () async {
    late Uri requested;
    final client = MosqueDirectoryClient(
      baseUrl: 'https://pulse.test',
      httpClient: MockClient((request) async {
        requested = request.url;
        return http.Response(jsonEncode(_body), 200);
      }),
    );

    final found = await client.search(lat: 9.56, lng: 44.065);

    expect(requested.path, '/api/public/mosques');
    expect(requested.queryParameters['lat'], '9.56');
    expect(requested.queryParameters['lng'], '44.065');
    expect(requested.queryParameters['radius_km'], '25.0');
    expect(requested.queryParameters.containsKey('q'), isFalse);
    expect(found.map((m) => m.id), [3, 5]);
    expect(found.first.distanceLabel, '420 m');
    expect(found.last.distanceLabel, '3.0 km');
    expect(found.last.city, isNull);
  });

  test('a name search sends q and no position', () async {
    late Uri requested;
    final client = MosqueDirectoryClient(
      baseUrl: 'https://pulse.test',
      httpClient: MockClient((request) async {
        requested = request.url;
        return http.Response(jsonEncode({'mosques': []}), 200);
      }),
    );

    final found = await client.search(query: '  sahal ');

    expect(requested.queryParameters['q'], 'sahal');
    expect(requested.queryParameters.containsKey('lat'), isFalse);
    expect(found, isEmpty);
  });

  test('turns a server error into a DirectoryException with the server message', () async {
    final client = MosqueDirectoryClient(
      baseUrl: 'https://pulse.test',
      httpClient: MockClient((request) async {
        return http.Response(jsonEncode({'error': 'Send lat and lng, or q'}), 400);
      }),
    );

    await expectLater(
      client.search(),
      throwsA(isA<DirectoryException>()
          .having((e) => e.statusCode, 'statusCode', 400)
          .having((e) => e.message, 'message', 'Send lat and lng, or q')),
    );
  });
}
