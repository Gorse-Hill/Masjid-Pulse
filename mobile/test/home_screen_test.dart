import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:masjid_pulse_mobile/features/home/home_screen.dart';

void main() {
  testWidgets('home offers the mosque finder and a mosque ID field', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    expect(find.text('Select Mosque'), findsOneWidget);
    expect(find.text('Find a mosque'), findsOneWidget);
    expect(find.text('Mosque ID'), findsOneWidget);
    expect(find.text('Load Times'), findsOneWidget);
  });
}
