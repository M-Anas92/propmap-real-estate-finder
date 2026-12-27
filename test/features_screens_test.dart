import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/screens/compare/compare_screen.dart';
import 'package:propmap/screens/property_details/widgets/full_screen_gallery.dart';
import 'package:propmap/screens/property_details/widgets/property_gallery.dart';
import 'package:propmap/widgets/property_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'details_test.dart' show openVillaDetails;
import 'fakes.dart';
import 'test_helpers.dart';

void main() {
  group('Compare screen', () {
    testWidgets('empty state, then a table with a remove button', (
      tester,
    ) async {
      final app = await pumpLoggedIn(tester);
      final compare = app.services.compare;

      // Nothing selected: the floating Compare button is hidden.
      expect(find.textContaining('Compare ('), findsNothing);

      compare.toggle('p1');
      compare.toggle('p2');
      await tester.pumpAndSettle();
      expect(find.text('Compare (2)'), findsOneWidget);
      await tester.tap(find.text('Compare (2)'));
      await tester.pumpAndSettle();

      expect(find.byType(CompareScreen), findsOneWidget);
      expect(find.text('Modern Family Villa'), findsOneWidget);
      expect(find.text('Hillside Luxury Apartment'), findsOneWidget);
      expect(find.text('Bedrooms'), findsOneWidget);
      expect(find.text('Best'), findsWidgets); // highlighted best values

      // Remove one, then clear the rest.
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();
      expect(compare.ids, ['p2']);

      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Clear All').last);
      await tester.pumpAndSettle();
      expect(compare.isEmpty, isTrue);
      expect(find.text('Nothing to compare yet'), findsOneWidget);
    });

    testWidgets('a fourth property shows a helpful message', (tester) async {
      final app = await pumpLoggedIn(tester);
      for (final id in ['p2', 'p3', 'p4']) {
        app.services.compare.toggle(id);
      }
      await tester.pumpAndSettle();

      // The first card on Home is p1 (Modern Family Villa).
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) => w is Icon && w.semanticLabel == 'Add to compare',
            )
            .hitTestable()
            .first,
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text(
          'You can compare up to 3 properties. Remove one to add another.',
        ),
        findsOneWidget,
      );
      expect(app.services.compare.ids, ['p2', 'p3', 'p4']);
    });
  });

  group('Image gallery', () {
    testWidgets('tap opens full screen with counter, swipe and back', (
      tester,
    ) async {
      await openVillaDetails(tester);
      await tester.tap(find.text('Tap to expand'));
      await tester.pumpAndSettle();

      expect(find.byType(FullScreenGallery), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsWidgets); // pinch-to-zoom
      Finder inViewer(String text) => find.descendant(
        of: find.byType(FullScreenGallery),
        matching: find.text(text),
      );
      expect(inViewer('1 / 4'), findsOneWidget);

      await tester.drag(find.byType(PageView).last, const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(inViewer('2 / 4'), findsOneWidget);

      await tester.tap(find.byTooltip('Back').last);
      await tester.pumpAndSettle();
      expect(find.byType(FullScreenGallery), findsNothing);
      // The small gallery now shows the same photo.
      expect(find.text('2 / 4'), findsOneWidget);
    });

    testWidgets('double tap zooms in, double tap again zooms out', (
      tester,
    ) async {
      await openVillaDetails(tester);
      await tester.tap(find.text('Tap to expand'));
      await tester.pumpAndSettle();

      final viewer = find.byType(InteractiveViewer).first;
      TransformationController controller() =>
          tester.widget<InteractiveViewer>(viewer).transformationController!;

      await tester.tap(viewer);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(viewer);
      await tester.pumpAndSettle();
      expect(controller().value.getMaxScaleOnAxis(), greaterThan(2));

      await tester.tap(viewer);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(viewer);
      await tester.pumpAndSettle();
      expect(controller().value.getMaxScaleOnAxis(), closeTo(1, 0.01));
    });

    testWidgets('a property with no photos shows a placeholder', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PropertyGallery(images: [], title: 'No photos'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PropertyImage), findsOneWidget);
      expect(find.byIcon(Icons.home_work_outlined), findsOneWidget);
      expect(tester.takeException(), isNull); // no overflow
    });
  });

  group('Buy / Rent request', () {
    testWidgets('saves a Pending request and blocks a second one', (
      tester,
    ) async {
      final app = await pumpLoggedIn(tester);
      await openVillaDetails(tester, alreadyPumped: true);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Buy'));
      await tester.pumpAndSettle();
      expect(find.text('Request to Buy'), findsOneWidget);
      expect(find.textContaining('not a payment'), findsOneWidget);

      // A far-too-low offer is rejected.
      final offer = find.widgetWithText(TextFormField, 'Your offer (PKR)');
      await tester.enterText(offer, '1000');
      await tester.ensureVisible(find.text('Send Buy Request'));
      await tester.tap(find.text('Send Buy Request'));
      await tester.pumpAndSettle();
      expect(
        find.text('Offer must be at least half the listed price'),
        findsOneWidget,
      );

      await tester.enterText(offer, '44000000');
      await tester.ensureVisible(find.text('Send Buy Request'));
      await tester.tap(find.text('Send Buy Request'));
      await tester.pumpAndSettle();
      expect(find.text('Buy request submitted'), findsOneWidget);
      final saved = app.db.requests[testUser.uid]!.single;
      expect(saved.propertyId, 'p1');
      expect(saved.offerPrice, 44000000);
      expect(saved.status, 'Pending');

      // My Requests lists it; opening the form again says it is pending.
      await tester.tap(find.text('View My Requests'));
      await tester.pumpAndSettle();
      expect(find.text('My Requests'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('PKR 4.40 Crore'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel request'));
      await tester.pumpAndSettle();
      expect(find.text('Cancelled'), findsOneWidget);
      expect(app.db.requests[testUser.uid]!.single.status, 'Cancelled');
    });
  });

  group('Dark mode', () {
    testWidgets('the Profile switch turns dark mode on and saves it', (
      tester,
    ) async {
      final app = await pumpLoggedIn(tester);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      final darkSwitch = find.widgetWithText(SwitchListTile, 'Dark mode');
      await tester.scrollUntilVisible(
        darkSwitch,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.tap(darkSwitch);
      await tester.pumpAndSettle();

      expect(app.services.theme.isDark, isTrue);
      final context = tester.element(find.text('Dark mode'));
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(
        Theme.of(context).scaffoldBackgroundColor,
        const Color(0xFF101418),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'dark');
    });
  });

  group('Recently viewed on Home', () {
    testWidgets('an opened property appears in the Home section', (
      tester,
    ) async {
      final app = await pumpLoggedIn(tester);
      expect(app.services.recentlyViewed.views, isEmpty);

      await openVillaDetails(tester, alreadyPumped: true);
      expect(app.services.recentlyViewed.views.single.propertyId, 'p1');

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Recently Viewed'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('View all'), findsWidgets);
    });
  });
}
