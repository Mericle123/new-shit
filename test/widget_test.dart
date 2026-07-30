import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:booking_phase/auth.dart';
import 'package:booking_phase/main.dart';

void main() {
  testWidgets('home page matches the supplied UI structure', (tester) async {
    tester.view.physicalSize = const Size(390, 795);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const BookingApp(initialSession: AppSession.member()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Good Morning Alex!'), findsOneWidget);
    expect(find.text('Athletic\nCommons'), findsOneWidget);
    expect(find.text('Explore Sports'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Swimming'), findsNothing);
    expect(find.text('FEATURED DEALS'), findsOneWidget);
    expect(find.text('Unlock 20% Off\nWeekend Slots'), findsOneWidget);
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/home_screen.png'),
    );

    await tester.tap(find.text('See All'));
    await tester.pumpAndSettle();
    expect(find.text('Featured Deals'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
    await tester.tap(find.text('Nearest'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.text('Search grounds, gyms or sports'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Gym');
    await tester.pumpAndSettle();
    expect(find.text('Athletic Commons Elite Gym'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_none_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Booking confirmed'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tennis'));
    await tester.pumpAndSettle();
    expect(find.text('6 Tennis venues found'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Grounds Near Me'), findsOneWidget);
    expect(find.text('Trending Near You'), findsOneWidget);
    expect(find.text('Locate Me'), findsOneWidget);

    await tester.tap(find.text('See all').first);
    await tester.pumpAndSettle();
    expect(find.text('Trending Near You'), findsOneWidget);
    expect(find.text('Top rated'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Basketball'));
    await tester.pumpAndSettle();
    expect(find.text('8 Basketball venues found'), findsOneWidget);
    expect(find.text('The Loft Courts'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gym'));
    await tester.pumpAndSettle();
    expect(find.text('3 gyms found'), findsOneWidget);
    expect(find.text('Athletic Commons Elite Gym'), findsOneWidget);
    await tester.tap(find.text('Athletic Commons Elite Gym'));
    await tester.pumpAndSettle();
    expect(find.text('Athletic Commons\nElite Gym'), findsOneWidget);
    expect(find.text('Select Membership\nPlan'), findsOneWidget);
    await tester.tap(find.text('Reserve Membership'));
    await tester.pumpAndSettle();
    expect(find.text('Membership Period'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Continue to Payment  →'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(SingleChildScrollView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Continue to Payment  →'));
    await tester.pumpAndSettle();
    expect(find.text('Guest information'), findsOneWidget);
    await tester.tap(find.text('Continue  →'));
    await tester.pumpAndSettle();
    expect(find.text('Select a Professional Trainer'), findsOneWidget);
    await tester.tap(find.text('Marcus Vance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Grounds Near Me'), findsOneWidget);

    await tester.tap(find.text('Where to play?'));
    await tester.pumpAndSettle();
    expect(find.text('7 places found'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Silverstone');
    await tester.pumpAndSettle();
    expect(find.text('1 place found'), findsOneWidget);
    expect(find.text('Silverstone Arena'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Filters'), findsOneWidget);
    await tester.tap(find.text('Football'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();
    expect(find.text('Football'), findsWidgets);
    expect(find.text('Silverstone Arena'), findsOneWidget);

    await tester.tap(find.text('Silverstone Arena'));
    await tester.pumpAndSettle();
    expect(find.text('Grand Slam Indoor\nCourt'), findsOneWidget);

    await tester.tap(find.text('Friday, May 17, 2024'));
    await tester.pumpAndSettle();
    expect(find.text('May 2024'), findsWidgets);
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reserve'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm & Pay'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Confirm and Pay'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(SingleChildScrollView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Confirm and Pay'));
    await tester.pumpAndSettle();
    expect(find.text('Booking\nConfirmed!'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Return to Home'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(SingleChildScrollView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Return to Home'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Alex Thompson'), findsOneWidget);
    expect(find.text('My Membership'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Riverside Sports Hub'), findsOneWidget);
    expect(find.text('Westfield Tennis Club'), findsOneWidget);
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('Central Arena Park'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);

    await tester.tap(find.text('Personal Information'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Push Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Booking updates'), findsOneWidget);
    expect(find.text('Offers and deals'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('How it Works'));
    await tester.pumpAndSettle();
    expect(find.text('Discover a venue'), findsOneWidget);
    expect(find.text('Confirm securely'), findsOneWidget);
  });
}
