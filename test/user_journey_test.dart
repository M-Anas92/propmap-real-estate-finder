import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/screens/search/search_screen.dart';

import 'test_helpers.dart';

/// One long test that walks through the app the way a user (or the
/// instructor during the demo) would, to check that navigation and shared
/// state work together across screens.
void main() {
  testWidgets('full journey: sign up → browse → search → favorite → profile', (
    tester,
  ) async {
    final app = await pumpPropMap(tester);
    final favorites = app.favorites;

    // Splash → onboarding → skip → role (Buyer) → login → sign up.
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue as Buyer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sara Ahmed');
    await tester.enterText(fields.at(1), 'sara@example.com');
    await tester.enterText(fields.at(2), '03001234567');
    await tester.enterText(fields.at(3), 'propmap123');
    await tester.enterText(fields.at(4), 'propmap123');
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Home greets the new user by first name.
    expect(find.text('Welcome, Sara 👋'), findsOneWidget);

    // Search from Home for Islamabad rentals.
    await tester.tap(find.text('Rent'));
    await tester.tap(find.text('Apartments'));
    await tester.enterText(find.byType(TextField).first, 'Islamabad');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Search'));
    await tester.pumpAndSettle();
    expect(find.text('Search Properties'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('1 result'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(SearchScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('1 result'), findsOneWidget);

    // Open the result, favorite it, go back: still on the Search tab.
    await tester.scrollUntilVisible(
      find.text('Executive Penthouse'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(SearchScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // Move the card above the floating bottom navigation before tapping.
    await tester.drag(
      find
          .descendant(
            of: find.byType(SearchScreen),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Executive Penthouse'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Search Properties'), findsOneWidget);
    expect(favorites.isFavorite('p12'), isTrue);

    // Favorites tab shows it.
    await tester.tap(find.text('Favorites').last);
    await tester.pumpAndSettle();
    expect(find.text('1 saved'), findsOneWidget);

    // Profile shows the signed-up details; Android Back returns to Home.
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('sara@example.com'), findsWidgets);
    expect(find.text('03001234567'), findsOneWidget);

    // The account, profile and favorite were saved to the (fake) database.
    expect(
      app.db.users['uid-sara@example.com']!.profile.fullName,
      'Sara Ahmed',
    );
    expect(app.db.favorites['uid-sara@example.com'], {'p12'});

    await tester.binding.handlePopRoute(); // simulates Android Back button
    await tester.pumpAndSettle();
    expect(find.text('Featured Properties'), findsOneWidget);
  });
}
