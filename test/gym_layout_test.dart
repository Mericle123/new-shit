import 'package:booking_phase/gym_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('gym results cards fit the mobile layout', (tester) async {
    tester.view.physicalSize = const Size(390, 795);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: GymResultsScreen(
          onNavigate: (_) {},
          header: const SizedBox(height: 156),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 gyms found'), findsOneWidget);
    expect(find.text('Athletic Commons Elite Gym'), findsOneWidget);
  });
}
