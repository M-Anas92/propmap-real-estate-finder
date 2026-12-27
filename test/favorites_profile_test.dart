import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'test_helpers.dart';

Future<void> goToTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('Favorites', () {
    testWidgets('empty state with Explore Properties → Search tab', (
      tester,
    ) async {
      await pumpLoggedIn(tester);
      await goToTab(tester, 'Favorites');
      expect(find.text('Your next home starts here'), findsOneWidget);

      await tester.tap(find.text('Explore Properties'));
      await tester.pumpAndSettle();
      expect(find.text('Search Properties'), findsOneWidget);
    });

    testWidgets('shows saved count; heart removes the property', (
      tester,
    ) async {
      final favorites = (await pumpLoggedIn(tester)).favorites;
      await favorites.toggle('p1');
      await favorites.toggle('p2');
      await goToTab(tester, 'Favorites');
      expect(find.text('2 saved'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Remove from favorites').first);
      await tester.pumpAndSettle();
      expect(find.text('1 saved'), findsOneWidget);
    });

    testWidgets('swipe removes and Undo restores', (tester) async {
      final favorites = (await pumpLoggedIn(tester)).favorites;
      await favorites.toggle('p1');
      await goToTab(tester, 'Favorites');

      await tester.drag(
        find.text('Modern Family Villa').hitTestable(),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
      expect(favorites.isFavorite('p1'), isFalse);
      expect(find.text('Your next home starts here'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(favorites.isFavorite('p1'), isTrue);
    });

    testWidgets('favorites are saved to the user account', (tester) async {
      final app = await pumpLoggedIn(tester);
      await app.favorites.toggle('p3');
      expect(app.db.favorites['uid-ali'], contains('p3'));
    });

    testWidgets('saved favorites load when the user signs in', (tester) async {
      final db = FakeDatabase()..favorites['uid-ali'] = {'p2'};
      await pumpLoggedIn(tester, db: db);
      await goToTab(tester, 'Favorites');
      expect(find.text('1 saved'), findsOneWidget);
      expect(
        find.text('Hillside Luxury Apartment').hitTestable(),
        findsOneWidget,
      );
    });
  });

  group('Profile', () {
    testWidgets('shows profile, settings and about', (tester) async {
      await pumpLoggedIn(tester);
      await goToTab(tester, 'Profile');
      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Ali Khan'), findsWidgets);
      expect(find.text('ali.khan@mail.com'), findsWidgets);
      expect(find.text('AK'), findsOneWidget); // initials avatar
      expect(find.text('Personal information'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('About PropMap'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About PropMap'));
      await tester.pumpAndSettle();
      expect(find.text('Version 1.0.0'), findsOneWidget);
    });

    testWidgets('notifications switch is saved', (tester) async {
      final app = await pumpLoggedIn(tester);
      await goToTab(tester, 'Profile');
      final notifications = find.widgetWithText(
        SwitchListTile,
        'Notifications',
      );
      await tester.scrollUntilVisible(
        notifications,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(notifications);
      await tester.pumpAndSettle();
      expect(app.db.users['uid-ali']!.notificationsEnabled, isFalse);
    });

    testWidgets('edit profile validates and saves', (tester) async {
      final app = await pumpLoggedIn(tester);
      await goToTab(tester, 'Profile');
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'A');
      await tester.enterText(fields.at(2), '123');
      await tester.tap(find.text('Save Changes'));
      await tester.pump();
      expect(find.text('Name must be at least 3 characters'), findsOneWidget);
      expect(
        find.text('Enter a valid number, e.g. 03001234567'),
        findsOneWidget,
      );

      await tester.enterText(fields.at(0), 'Ali Raza Khan');
      await tester.enterText(fields.at(2), '03211234567');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsOneWidget); // back on Profile
      expect(find.text('Ali Raza Khan'), findsWidgets);
      expect(find.text('03211234567'), findsOneWidget);
      expect(app.db.users['uid-ali']!.profile.phone, '03211234567');
    });

    testWidgets('email cannot be edited (it is the sign-in address)', (
      tester,
    ) async {
      await pumpLoggedIn(tester);
      await goToTab(tester, 'Profile');
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      final email = tester.widget<TextFormField>(
        find.byType(TextFormField).at(1),
      );
      expect(email.enabled, isFalse);
    });

    testWidgets('logout asks to confirm and returns to the role screen', (
      tester,
    ) async {
      final app = await pumpLoggedIn(tester);
      await goToTab(tester, 'Profile');
      await tester.scrollUntilVisible(
        find.text('Logout'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      // Move it above the floating bottom navigation bar before tapping.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      // The next person picks Buyer or Seller before signing in.
      expect(find.text('How will you use PropMap?'), findsOneWidget);
      expect(app.authService.isLoggedIn, isFalse);
    });
  });
}
