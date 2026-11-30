import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:masjid_pulse_mobile/data/models/mosque_summary.dart';
import 'package:masjid_pulse_mobile/features/finder/finder_screen.dart';
import 'package:masjid_pulse_mobile/services/device_location.dart';
import 'package:masjid_pulse_mobile/services/mosque_directory_client.dart';

MosqueDirectoryClient _client() => MosqueDirectoryClient(
      baseUrl: 'https://pulse.test',
      httpClient: MockClient((request) async {
        return http.Response(
          jsonEncode({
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
            ],
          }),
          200,
        );
      }),
    );

Future<MosqueSummary?> _openFinder(WidgetTester tester, Future<LatLng?> Function() locate) async {
  MosqueSummary? picked;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async {
            picked = await Navigator.of(context).push<MosqueSummary>(
              MaterialPageRoute(builder: (_) => FinderScreen(client: _client(), locate: locate)),
            );
          },
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return picked;
}

void main() {
  testWidgets('mosques near me lists results with distance and returns the one tapped', (tester) async {
    MosqueSummary? picked;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              picked = await Navigator.of(context).push<MosqueSummary>(MaterialPageRoute(
                builder: (_) => FinderScreen(
                  client: _client(),
                  locate: () async => (lat: 9.56, lng: 44.065),
                ),
              ));
            },
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mosques near me'));
    await tester.pumpAndSettle();

    expect(find.text('Al-Iimaan'), findsOneWidget);
    expect(find.text('Hargeisa · 420 m'), findsOneWidget);

    await tester.tap(find.text('Al-Iimaan'));
    await tester.pumpAndSettle();
    expect(picked?.id, 3);
  });

  testWidgets('says so when location is off and points to the name search', (tester) async {
    await _openFinder(tester, () async => null);

    await tester.tap(find.text('Mosques near me'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Search by name or city instead'), findsOneWidget);
  });
}
