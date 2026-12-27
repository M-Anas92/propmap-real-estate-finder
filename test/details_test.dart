import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Logs in and opens "Modern Family Villa" (p1) from the Home carousel.
Future<void> openVillaDetails(
  WidgetTester tester, {
  bool alreadyPumped = false,
}) async {
  if (!alreadyPumped) await pumpLoggedIn(tester);
  await tester.tap(find.text('Modern Family Villa').hitTestable());
  await tester.pumpAndSettle();
  expect(find.text('Property Details'), findsOneWidget);
}

void main() {
  testWidgets('shows summary, specs, description, features and owner', (
    tester,
  ) async {
    await openVillaDetails(tester);
    expect(find.text('HOUSE FOR SALE'), findsOneWidget);
    expect(find.text('Added 2 days ago'), findsOneWidget);
    expect(find.text('DHA Phase 6, Lahore'), findsOneWidget);
    expect(find.text('PKR 4.50 Crore'), findsOneWidget);
    expect(find.text('Bedrooms'), findsOneWidget);
    expect(find.text('About this home'), findsOneWidget);
    expect(find.text('1 / 4'), findsOneWidget); // gallery counter

    await tester.scrollUntilVisible(
      find.text('Ahmed Raza'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Private lawn'), findsOneWidget);
    expect(find.text('AR'), findsOneWidget); // owner initials
  });

  testWidgets('the card photo flies into the gallery (shared Hero tag)', (
    tester,
  ) async {
    await openVillaDetails(tester);
    final heroes = tester.widgetList<Hero>(find.byType(Hero));
    expect(heroes.map((h) => h.tag), contains(startsWith('home-')));
  });

  testWidgets('tapping a thumbnail changes the gallery photo', (tester) async {
    await openVillaDetails(tester);
    // Thumbnails are the small images below the main photo; tap the 3rd.
    final thumbnails = find.descendant(
      of: find.byType(ListView).at(1),
      matching: find.byType(Image),
    );
    await tester.tap(thumbnails.at(2));
    await tester.pumpAndSettle();
    expect(find.text('3 / 4'), findsOneWidget);
  });

  testWidgets('heart in the header adds and removes the favorite', (
    tester,
  ) async {
    await openVillaDetails(tester);
    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove from favorites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add to favorites'), findsOneWidget);
  });

  testWidgets('favorite added on details shows in Favorites tab', (
    tester,
  ) async {
    await openVillaDetails(tester);
    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text('Modern Family Villa').hitTestable(), findsOneWidget);
  });

  testWidgets('Contact Owner validates and saves the enquiry', (tester) async {
    final app = await pumpLoggedIn(tester);
    await openVillaDetails(tester, alreadyPumped: true);
    await tester.tap(find.text('Contact Owner'));
    await tester.pumpAndSettle();

    expect(find.text('+92 300 1112233'), findsOneWidget);
    expect(find.textContaining('saved with PropMap'), findsOneWidget);
    // The form starts with the brief's default message and profile details.
    expect(
      find.text(
        'Hello, I am interested in this property. '
        'Please provide more information.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ali Khan'), findsWidgets);

    // Empty fields are rejected with clear messages.
    final fields = find.byType(TextFormField);
    for (var i = 0; i < 4; i++) {
      await tester.enterText(fields.at(i), '');
    }
    await tester.ensureVisible(find.text('Submit Inquiry'));
    await tester.tap(find.text('Submit Inquiry'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);
    expect(find.text('Please write a message'), findsOneWidget);
    expect(app.db.enquiries, isEmpty);

    // Valid details are saved, the form is cleared and success is shown.
    await tester.enterText(fields.at(0), 'Ali Khan');
    await tester.enterText(fields.at(1), 'ali.khan@mail.com');
    await tester.enterText(fields.at(2), '03001234567');
    await tester.enterText(fields.at(3), 'Is this villa still available?');
    await tester.ensureVisible(find.text('Submit Inquiry'));
    await tester.tap(find.text('Submit Inquiry'));
    await tester.pumpAndSettle();
    expect(find.text('Inquiry submitted'), findsOneWidget);
    expect(app.db.enquiries.single['propertyId'], 'p1');
    expect(app.db.enquiries.single['senderName'], 'Ali Khan');
    expect(app.db.enquiries.single['senderPhone'], '03001234567');

    // My Inquiries lists it with its status.
    await tester.tap(find.text('View My Inquiries'));
    await tester.pumpAndSettle();
    expect(find.text('My Inquiries'), findsOneWidget);
    expect(find.text('Modern Family Villa'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('Is this villa still available?'), findsOneWidget);
  });
}
