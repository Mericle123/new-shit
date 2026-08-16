import 'package:booking_phase/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('every settings option opens a functional destination', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 795);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: SettingsScreen(onNavigate: (_) {})),
    );
    await tester.pumpAndSettle();

    const routes = <String, String>{
      'Personal Information': 'Save changes',
      'Payments & Payouts': 'Payment methods',
      'Security': 'Sign-in security',
      'Push Notifications': 'Booking updates',
      'Email Preferences': 'Community newsletter',
      'How it Works': 'Discover a venue',
      'Contact Support': 'Send support request',
      'Safety Center': 'Safety tools',
      'Terms of Service': 'Using Athletic Commons',
      'Privacy Policy': 'Information we use',
    };

    for (final route in routes.entries) {
      await tester.scrollUntilVisible(
        find.text(route.key),
        240,
        scrollable: find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text(route.key));
      await tester.pumpAndSettle();
      expect(find.text(route.value), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
    }

    await tester.scrollUntilVisible(
      find.text('Log Out'),
      240,
      scrollable: find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
}
