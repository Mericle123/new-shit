import 'package:booking_phase/main.dart';
import 'package:booking_phase/main_admin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> signIn(WidgetTester tester, {required String account}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), account);
  await tester.enterText(fields.at(1), 'Athletic@123');
  await tester.pump();
  await tester.ensureVisible(find.text('Sign in securely'));
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in securely'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 950));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('customer app opens publicly without a login wall', (
    tester,
  ) async {
    await tester.pumpWidget(const BookingApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome!'), findsOneWidget);
    expect(find.text('Explore Sports'), findsOneWidget);
    expect(find.text('Sign in securely'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Your bookings,\nwherever you play'), findsOneWidget);
    expect(
      find.text('Browse Athletic Commons freely—no account required.'),
      findsOneWidget,
    );
    expect(find.text('Continue exploring'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('admin app starts protected and rejects member accounts', (
    tester,
  ) async {
    await tester.pumpWidget(const AdminBookingApp());
    await tester.pumpAndSettle();

    expect(find.text('Admin access'), findsOneWidget);
    expect(find.text('Welcome!'), findsNothing);

    await signIn(tester, account: 'user');

    expect(
      find.text(
        'This account does not have access to the Athletic Commons Admin app.',
      ),
      findsOneWidget,
    );
    expect(find.text('Admin access'), findsOneWidget);
  });

  testWidgets('admin app routes an administrator to the partner portal', (
    tester,
  ) async {
    await tester.pumpWidget(const AdminBookingApp());
    await tester.pumpAndSettle();

    await signIn(tester, account: 'admin');

    expect(find.text('PARTNER PORTAL'), findsOneWidget);
    expect(find.text('Welcome back, Marcus'), findsOneWidget);
  });
}
