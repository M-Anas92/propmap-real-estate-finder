import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/utils/price_formatter.dart';

import 'test_helpers.dart';

/// Opens the app (logged in) and switches to the Search tab.
Future<void> openSearchTab(WidgetTester tester) async {
  await pumpLoggedIn(tester);
  await tester.tap(find.text('Search').last); // bottom navigation label
  await tester.pumpAndSettle();
  expect(find.text('Search Properties'), findsOneWidget);
}

Finder resultsCount(String text) => find.text(text);

Future<void> tapApply(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Apply Filters'));
  await tester.tap(find.text('Apply Filters'));
  await tester.pumpAndSettle();
}

void main() {
  test('PriceFormatter', () {
    expect(PriceFormatter.short(45000000), '4.50 Crore');
    expect(PriceFormatter.short(8500000), '85.00 Lakh');
    expect(PriceFormatter.withCommas(1234567), '1,234,567');
  });

  testWidgets('default search shows all Buy listings (9)', (tester) async {
    await openSearchTab(tester);
    expect(resultsCount('9 results'), findsOneWidget);
  });

  testWidgets('city chip + Rent + Apply updates the results', (tester) async {
    await openSearchTab(tester);
    await tester.tap(find.text('Islamabad'));
    await tester.tap(find.text('Rent'));
    await tapApply(tester);

    // Islamabad rentals in sample data: Executive Penthouse and the
    // Blue Area office floor.
    expect(resultsCount('2 results'), findsOneWidget);
    expect(find.text('Executive Penthouse'), findsOneWidget);
  });

  testWidgets('property type dropdown filters to plots', (tester) async {
    await openSearchTab(tester);
    await tester.tap(find.text('All types'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plots').last);
    await tester.pumpAndSettle();
    await tapApply(tester);

    expect(resultsCount('2 results'), findsOneWidget);
    expect(find.text('Residential Plot'), findsOneWidget);
  });

  testWidgets('price range filters and shows Lakh/Crore helper', (
    tester,
  ) async {
    await openSearchTab(tester);
    final priceFields = find.byType(TextFormField);
    // Fields: 0 = text search, then min price, max price.
    await tester.enterText(priceFields.at(1), '30000000');
    await tester.enterText(priceFields.at(2), '40000000');
    await tester.pump();
    expect(find.text('= 3.00 Crore'), findsOneWidget);

    await tapApply(tester);
    // Buy listings between 3 and 4 crore: p2 (3.25) and p3 (3.80).
    expect(resultsCount('2 results'), findsOneWidget);
  });

  testWidgets('max lower than min shows a validation error', (tester) async {
    await openSearchTab(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '5000000');
    await tester.enterText(fields.at(2), '1000000');
    await tapApply(tester);
    expect(find.text('Must be ≥ min price'), findsOneWidget);
    expect(resultsCount('9 results'), findsOneWidget); // not applied
  });

  testWidgets('no matches shows empty state; Clear All resets', (tester) async {
    await openSearchTab(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Quetta');
    await tapApply(tester);
    expect(find.text('No properties found'), findsOneWidget);

    // The empty state's button is below the form, so scroll to it first.
    await tester.ensureVisible(find.text('Clear All').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear All').last);
    await tester.pumpAndSettle();
    expect(resultsCount('9 results'), findsOneWidget);
    expect(find.text('Quetta'), findsNothing); // text field emptied
  });

  testWidgets('filter icon hides and shows the form', (tester) async {
    await openSearchTab(tester);
    await tester.tap(find.byTooltip('Hide filters'));
    await tester.pumpAndSettle();
    expect(find.text('Apply Filters'), findsNothing);

    await tester.tap(find.byTooltip('Show filters'));
    await tester.pumpAndSettle();
    expect(find.text('Apply Filters'), findsOneWidget);
  });
}
