import 'package:booking_phase/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('nearby grounds stay inside the 20 km GPS radius', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 795);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: NearbyGroundsScreen(
          userLatitude: 27.4728,
          userLongitude: 89.6393,
          radiusKm: 20,
          onNavigate: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Grounds within 20 km'), findsOneWidget);
    expect(find.text('9 grounds nearby'), findsOneWidget);
    expect(find.textContaining('20 km radius'), findsOneWidget);
    expect(find.text('Silverstone Arena'), findsOneWidget);
  });
}
