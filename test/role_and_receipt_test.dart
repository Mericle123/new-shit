import 'package:booking_phase/admin_portal.dart';
import 'package:booking_phase/auth.dart';
import 'package:booking_phase/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> signIn(WidgetTester tester, {required String account}) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), account);
    await tester.enterText(fields.at(1), 'Athletic@123');
    await tester.pump();
    await tester.ensureVisible(find.text('Sign in securely'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in securely'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('login validates and automatically routes an admin account', (
    tester,
  ) async {
    await tester.pumpWidget(const BookingApp(requireAuthentication: true));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in securely'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Sign in securely'),
          )
          .onPressed,
      isNull,
    );

    await signIn(tester, account: 'admin');

    expect(find.text('PARTNER PORTAL'), findsOneWidget);
    expect(find.text('Welcome back, Marcus'), findsOneWidget);
    expect(find.text('Add Ground'), findsOneWidget);
    expect(find.text('View Reports'), findsOneWidget);

    await tester.tap(find.text('MS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('super admin receives owner and protected management tools', (
    tester,
  ) async {
    await tester.pumpWidget(const BookingApp(requireAuthentication: true));

    await signIn(tester, account: 'superadmin');

    expect(find.text('SUPER ADMIN'), findsOneWidget);
    expect(find.text('Platform overview'), findsOneWidget);
    expect(find.text('Owners'), findsOneWidget);
    expect(find.text('Admins & roles'), findsOneWidget);
    expect(find.text('Security center'), findsOneWidget);

    await tester.ensureVisible(find.text('Admins & roles'));
    await tester.tap(find.text('Admins & roles'));
    await tester.pumpAndSettle();
    expect(find.text('Role & Permission Management'), findsOneWidget);
  });

  testWidgets('incorrect login shows a clear error state', (tester) async {
    await tester.pumpWidget(const BookingApp(requireAuthentication: true));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'admin');
    await tester.enterText(fields.at(1), 'incorrect-password');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in securely'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      find.text('The account details do not match. Check them and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('admin operational tabs and receipt routes work', (tester) async {
    await tester.pumpWidget(const BookingApp(requireAuthentication: true));
    await signIn(tester, account: 'admin');

    await tester.tap(find.text('Bookings').last);
    await tester.pumpAndSettle();
    expect(find.text('Manage Bookings'), findsOneWidget);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Marcus Rivera'), findsOneWidget);
    await tester.tap(find.text('Marcus Rivera'));
    await tester.pumpAndSettle();
    expect(find.text('Receipt'), findsOneWidget);
    expect(find.text('Booking Summary'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grounds').last);
    await tester.pumpAndSettle();
    expect(find.text('Grounds Management'), findsOneWidget);
    await tester.ensureVisible(find.text('The Emerald Arena'));
    final groundCard = find
        .ancestor(
          of: find.text('The Emerald Arena'),
          matching: find.byType(InkWell),
        )
        .first;
    await tester.tap(groundCard);
    await tester.pumpAndSettle();
    expect(find.text('Edit Ground Profile'), findsOneWidget);
    expect(find.text('Basic Information'), findsOneWidget);
  });

  testWidgets('profile booking opens a complete confirmation record', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const BookingApp(initialSession: AppSession.member()),
    );

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Central Arena Park'));
    await tester.tap(find.text('Central Arena Park'));
    await tester.pumpAndSettle();

    expect(find.text('Booking details'), findsOneWidget);
    expect(find.text('Confirmation record'), findsOneWidget);
    expect(find.text('AC-92834'), findsOneWidget);
    expect(find.text('Payment details'), findsOneWidget);
    expect(find.text('Alex Thompson'), findsOneWidget);
    expect(find.text('Add to Calendar'), findsOneWidget);
  });

  testWidgets('regular member cannot mount the admin portal', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminPortal(session: const AppSession.member(), onSignOut: () {}),
      ),
    );

    expect(find.text('Access restricted'), findsOneWidget);
    expect(find.textContaining('Admin portal'), findsOneWidget);
  });
}
