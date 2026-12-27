import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/widgets/purpose_toggle.dart';
import 'package:propmap/screens/search/search_screen.dart';
import 'package:propmap/data/sample_properties.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/models/search_filters.dart';

import 'test_helpers.dart';

void main() {
  group('SearchFilters', () {
    test('purpose and type', () {
      final rentApartments = const SearchFilters(
        purpose: PropertyPurpose.rent,
        type: PropertyType.apartment,
      ).apply(sampleProperties);
      expect(rentApartments, isNotEmpty);
      expect(
        rentApartments.every(
          (p) => p.isForRent && p.propertyType == PropertyType.apartment,
        ),
        isTrue,
      );
    });

    test('text query matches area and city words in any case', () {
      final results = const SearchFilters(
        query: 'dha LAHORE',
      ).apply(sampleProperties);
      expect(results.map((p) => p.id), contains('p1'));
      expect(results.every((p) => p.city == 'Lahore'), isTrue);
    });

    test('city and price range', () {
      final results = const SearchFilters(
        city: 'Islamabad',
        minPrice: 30000000,
        maxPrice: 40000000,
      ).apply(sampleProperties);
      expect(results.map((p) => p.id).toSet(), {'p2', 'p3'});
    });

    test('no match returns empty list', () {
      expect(
        const SearchFilters(query: 'Quetta').apply(sampleProperties),
        isEmpty,
      );
    });
  });

  group('Home screen', () {
    testWidgets('shows header, search, toggle, categories and featured', (
      tester,
    ) async {
      await pumpLoggedIn(tester);
      expect(find.text('Find Your Perfect Home'), findsOneWidget);
      expect(find.text('Search city or area'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PurposeToggle),
          matching: find.text('Buy'),
        ),
        findsOneWidget,
      );
      expect(find.text('Houses'), findsOneWidget);
      expect(find.text('Featured Properties'), findsOneWidget);
      // First featured buy-house in sample data.
      expect(find.text('Modern Family Villa').hitTestable(), findsOneWidget);
    });

    testWidgets('Rent toggle changes the featured properties', (tester) async {
      await pumpLoggedIn(tester);
      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      expect(find.text('Modern Family Villa'), findsNothing);
      expect(find.text('Furnished Family Home').hitTestable(), findsOneWidget);
    });

    testWidgets('Rent + Plots shows an empty state that can be cleared', (
      tester,
    ) async {
      await pumpLoggedIn(tester);
      await tester.tap(find.text('Rent'));
      await tester.tap(find.text('Plots'));
      await tester.pumpAndSettle();
      expect(find.text('No plots for rent'), findsOneWidget);

      await tester.tap(find.text('Show all types'));
      await tester.pumpAndSettle();
      expect(find.text('No plots for rent'), findsNothing);
    });

    testWidgets('searching from Home opens the Search tab with results', (
      tester,
    ) async {
      await pumpLoggedIn(tester);
      await tester.enterText(find.byType(TextField).first, 'Karachi');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Search'));
      await tester.pumpAndSettle();

      expect(find.text('Search Properties'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Elegant Bungalow'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(SearchScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Elegant Bungalow'), findsOneWidget); // Karachi house
    });

    testWidgets('tapping a card opens details; back returns to Home', (
      tester,
    ) async {
      await pumpLoggedIn(tester);
      await tester.tap(find.text('Modern Family Villa').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Property Details'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Featured Properties'), findsOneWidget);
    });

    testWidgets('heart on a card adds the property to Favorites tab', (
      tester,
    ) async {
      final favorites = (await pumpLoggedIn(tester)).favorites;
      await tester.tap(find.bySemanticsLabel('Add to favorites').first);
      await tester.pumpAndSettle();
      expect(favorites.isFavorite('p1'), isTrue);

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Modern Family Villa'), findsWidgets);
    });
  });
}
