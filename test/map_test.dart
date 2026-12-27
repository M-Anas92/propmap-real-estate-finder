import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/data/sample_properties.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/screens/map/property_map_screen.dart';
import 'package:propmap/screens/property_details/property_details_screen.dart';
import 'package:propmap/screens/search/search_screen.dart';
import 'package:propmap/utils/property_locations.dart';
import 'package:propmap/widgets/property_map.dart';

import 'test_helpers.dart';

final buyCount = sampleProperties
    .where((p) => p.purpose == PropertyPurpose.buy)
    .length;

/// Pins on the full map screen (not the small card underneath).
Finder mapPins() => find.descendant(
  of: find.byType(PropertyMapScreen),
  matching: find.byType(MapPin),
);

Future<void> openMapFromHome(WidgetTester tester) async {
  await pumpLoggedIn(tester);
  await tester.tap(find.byType(MapPreviewCard));
  await tester.pumpAndSettle();
  expect(find.byType(PropertyMapScreen), findsOneWidget);
}

void main() {
  group('PropertyLocations', () {
    Property withPlace(String id, String city, String location) =>
        sampleProperties.first.copyWithPlace(id, city, location);

    test('known areas are placed near their centre', () {
      final p = withPlace('x1', 'Lahore', 'DHA Phase 6');
      final pin = PropertyLocations.of(p);
      expect((pin.latitude - 31.4700).abs(), lessThan(0.003));
      expect((pin.longitude - 74.4560).abs(), lessThan(0.003));
    });

    test('the longest matching area wins ("DHA Phase 6" over "DHA")', () {
      final pin = PropertyLocations.of(
        withPlace('x2', 'Lahore', 'DHA Phase 6'),
      );
      final dha = PropertyLocations.of(withPlace('x2', 'Lahore', 'DHA'));
      expect(pin, isNot(dha));
    });

    test('unknown areas fall back to the city centre', () {
      final pin = PropertyLocations.of(withPlace('x3', 'Karachi', 'Somewhere'));
      final centre = PropertyLocations.cityCenters['karachi']!;
      expect((pin.latitude - centre.latitude).abs(), lessThan(0.011));
      expect((pin.longitude - centre.longitude).abs(), lessThan(0.011));
    });

    test('the same listing always gets the same pin', () {
      final a = PropertyLocations.of(sampleProperties[3]);
      final b = PropertyLocations.of(sampleProperties[3]);
      expect(a, b);
    });

    test('every sample listing is in its own city', () {
      for (final p in sampleProperties) {
        final pin = PropertyLocations.of(p);
        final centre = PropertyLocations.cityCenter(p.city);
        expect(
          (pin.latitude - centre.latitude).abs(),
          lessThan(0.3),
          reason: p.id,
        );
        expect(
          (pin.longitude - centre.longitude).abs(),
          lessThan(0.3),
          reason: p.id,
        );
      }
    });
  });

  testWidgets('Home map card opens the map with every Buy listing', (
    tester,
  ) async {
    await pumpLoggedIn(tester);
    expect(find.text('Map preview · $buyCount'), findsOneWidget);
    await tester.tap(find.byType(MapPreviewCard));
    await tester.pumpAndSettle();

    expect(find.byType(PropertyMapScreen), findsOneWidget);
    expect(find.text('$buyCount properties · All cities'), findsOneWidget);
    expect(mapPins(), findsNWidgets(buyCount));
    expect(find.text('© OpenStreetMap contributors'), findsWidgets);
  });

  testWidgets('choosing a city and Rent changes the pins', (tester) async {
    await openMapFromHome(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Lahore'));
    await tester.pumpAndSettle();
    final lahoreBuy = sampleProperties
        .where((p) => p.city == 'Lahore' && p.purpose == PropertyPurpose.buy)
        .length;
    expect(mapPins(), findsNWidgets(lahoreBuy));
    expect(find.text('$lahoreBuy properties · Lahore'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(PropertyMapScreen),
        matching: find.text('Rent'),
      ),
    );
    await tester.pumpAndSettle();
    final lahoreRent = sampleProperties
        .where((p) => p.city == 'Lahore' && p.purpose == PropertyPurpose.rent)
        .length;
    expect(mapPins(), findsNWidgets(lahoreRent));
  });

  testWidgets('tapping a pin shows the property; View details opens it', (
    tester,
  ) async {
    await openMapFromHome(tester);
    expect(find.textContaining('Tap a pin'), findsOneWidget);
    // Zoomed out to all of Pakistan the Lahore pins overlap, so pick the
    // city first (as a user would zoom in).
    await tester.tap(find.widgetWithText(ChoiceChip, 'Lahore'));
    await tester.pumpAndSettle();

    final villa = sampleProperties.firstWhere(
      (p) => p.title == 'Modern Family Villa',
    );
    await tester.tap(find.bySemanticsLabel(villa.title).last);
    await tester.pumpAndSettle();
    expect(find.text('View details'), findsOneWidget);
    expect(find.text(villa.formattedPrice), findsWidgets);

    await tester.tap(find.text('View details'));
    await tester.pumpAndSettle();
    expect(find.byType(PropertyDetailsScreen), findsOneWidget);
  });

  testWidgets('Search map card follows the applied filters', (tester) async {
    await pumpLoggedIn(tester);
    await tester.tap(find.text('Search').last);
    await tester.pumpAndSettle();

    Finder inSearch(Finder f) =>
        find.descendant(of: find.byType(SearchScreen), matching: f);
    final list = inSearch(find.byType(Scrollable)).first;

    final city = inSearch(find.text('Islamabad')).first;
    await tester.ensureVisible(city);
    await tester.tap(city);
    await tester.pump();
    await tester.ensureVisible(inSearch(find.text('Apply Filters')));
    await tester.tap(inSearch(find.text('Apply Filters')));
    await tester.pumpAndSettle();

    final islamabadBuy = sampleProperties
        .where((p) => p.city == 'Islamabad' && p.purpose == PropertyPurpose.buy)
        .length;
    final chip = inSearch(find.text('Map preview · $islamabadBuy'));
    await tester.scrollUntilVisible(chip, -200, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('$islamabadBuy properties · Islamabad'), findsOneWidget);
    expect(mapPins(), findsNWidgets(islamabadBuy));
  });
}

extension on Property {
  /// The same listing in another place (for the location tests).
  Property copyWithPlace(String id, String city, String location) {
    final map = Map<String, dynamic>.from(toMap(listedAt: DateTime(2026)))
      ..['city'] = city
      ..['location'] = location;
    return Property.fromMap(id, map);
  }
}
