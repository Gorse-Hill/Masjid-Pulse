import 'package:flutter_test/flutter_test.dart';
import 'package:masjid_pulse_mobile/app.dart';

void main() {
  testWidgets('home offers the mosque finder and a mosque ID field', (tester) async {
    await tester.pumpWidget(const MasjidPulseApp());

    expect(find.text('Select Mosque'), findsOneWidget);
    expect(find.text('Find a mosque'), findsOneWidget);
    expect(find.text('Mosque ID'), findsOneWidget);
    expect(find.text('Load Times'), findsOneWidget);
  });
}
