import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:propmap/models/listing_draft.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/screens/map/property_map_screen.dart';
import 'package:propmap/screens/seller/listing_form_screen.dart';
import 'package:propmap/screens/seller/location_picker_screen.dart';
import 'package:propmap/screens/seller/seller_dashboard_screen.dart';
import 'package:propmap/screens/seller/seller_navigation.dart';
import 'package:propmap/utils/property_locations.dart';

import 'fakes.dart';
import 'seller_screens_test.dart' show pumpSeller;
import 'test_helpers.dart';

ListingDraft draft({double? lat, double? lng}) => ListingDraft(
  title: 'Pinned Villa',
  description: 'Villa with an exact pin.',
  purpose: PropertyPurpose.buy,
  propertyType: PropertyType.house,
  city: 'Lahore',
  location: 'DHA Phase 6',
  address: '12, Block K',
  price: 45000000,
  area: '10 Marla',
  bedrooms: 5,
  bathrooms: 6,
  features: const [],
  latitude: lat,
  longitude: lng,
  newPhotos: [
    Uint8List.fromList([1, 2, 3]),
  ],
);

String pickerText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('picker-coordinates'))).data!;

/// Opens the Add / Edit form the way the Seller panel does.
Future<void> openForm(WidgetTester tester, ListingFormScreen form) async {
  final context = tester.element(find.byType(SellerDashboardScreen));
  SellerNav.push(context, form);
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('exact pin data', () {
    test('a listing reads its pin from Firestore and uses it on the map', () {
      final p = Property.fromMap('x', {
        'title': 'A',
        'city': 'Lahore',
        'location': 'DHA Phase 6',
        'latitude': 31.4711,
        'longitude': 74.4522,
      });
      expect(p.hasExactLocation, isTrue);
      expect(PropertyLocations.of(p), const LatLng(31.4711, 74.4522));
    });

    test('no pin = approximate area, and the draft clears old pins', () {
      final p = Property.fromMap('x', {'city': 'Lahore', 'location': 'DHA'});
      expect(p.hasExactLocation, isFalse);
      final fields = draft().fields();
      expect(fields.containsKey('latitude'), isTrue);
      expect(fields['latitude'], isNull);
      expect(fields['longitude'], isNull);
    });

    test('Pakistan box and known area centres', () {
      expect(PropertyLocations.isInPakistan(31.5, 74.3), isTrue);
      expect(PropertyLocations.isInPakistan(51.5, -0.1), isFalse); // London
      expect(
        PropertyLocations.areaCenter('Lahore', 'Bahria Town, Sector C'),
        const LatLng(31.3690, 74.1830),
      );
      expect(PropertyLocations.areaCenter('Lahore', 'Unknown Park'), isNull);
    });
  });

  testWidgets('seller drops a pin while adding a listing', (tester) async {
    final app = await pumpSeller(tester);
    await openForm(
      tester,
      ListingFormScreen(
        pickPhotos: () async => [
          Uint8List.fromList([1, 2, 3]),
        ],
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Garden Court House');
    await tester.enterText(fields.at(1), 'Bright corner house near a park.');
    await tester.enterText(fields.at(2), 'Bahria Town');
    await tester.enterText(fields.at(3), '7, Street 4, Bahria Town');
    await tester.enterText(fields.at(4), '32000000');
    await tester.enterText(fields.at(5), '8 Marla');
    await tapVisible(tester, find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.text('Lahore').last);
    await tester.pumpAndSettle();

    // The picker starts at the typed area (Bahria Town, Lahore).
    await tapVisible(tester, find.text('Drop pin on map'));
    expect(find.byType(LocationPickerScreen), findsOneWidget);
    expect(pickerText(tester), '31.36900, 74.18300');

    // Dragging the map right moves the pin to the west (smaller longitude).
    await tester.drag(find.byType(FlutterMap), const Offset(120, 0));
    await tester.pumpAndSettle();
    final moved = pickerText(tester);
    expect(moved, isNot('31.36900, 74.18300'));
    final lng = double.parse(moved.split(', ')[1]);
    expect(lng, lessThan(74.183));

    await tester.tap(find.text('Use this location'));
    await tester.pumpAndSettle();
    expect(find.byType(ListingFormScreen), findsOneWidget);
    expect(find.text('Pin set · $moved'), findsOneWidget);

    await tapVisible(tester, find.text('Select from gallery'));
    await tester.tap(find.text('Publish Property'));
    await tester.pumpAndSettle();

    expect(find.text('Property published'), findsOneWidget);
    final saved = app.db.properties.first;
    expect(saved.hasExactLocation, isTrue);
    expect(saved.longitude, closeTo(lng, 0.00001));
    expect(saved.latitude, closeTo(31.369, 0.001));
  });

  testWidgets('going back from the picker keeps the form without a pin', (
    tester,
  ) async {
    await pumpSeller(tester);
    await openForm(tester, const ListingFormScreen());
    await tapVisible(tester, find.text('Drop pin on map'));
    // No city yet: the picker starts with all of Pakistan.
    expect(pickerText(tester), '30.37530, 69.34510');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Drop pin on map'), findsOneWidget);
  });

  testWidgets('seller removes the pin on Edit', (tester) async {
    final db = FakeDatabase();
    final listing = await db.publishProperty(
      uid: testUser.uid,
      seller: testUserRecord.profile,
      draft: draft(lat: 31.4711, lng: 74.4522),
    );
    final app = await pumpSeller(tester, db: db);
    await openForm(tester, ListingFormScreen(original: listing));

    expect(find.text('Pin set · 31.47110, 74.45220'), findsOneWidget);
    await tapVisible(tester, find.text('Remove pin'));
    expect(find.text('Drop pin on map'), findsOneWidget);

    await tapVisible(tester, find.text('Save changes'));
    expect(find.text('Changes saved. Buyers see them now.'), findsOneWidget);
    expect(app.db.properties.first.hasExactLocation, isFalse);
  });

  testWidgets('buyers see the exact pin on the property map', (tester) async {
    final db = FakeDatabase();
    final listing = await db.publishProperty(
      uid: 'uid-other-seller',
      seller: testUserRecord.profile,
      draft: draft(lat: 31.4711, lng: 74.4522),
    );
    await pumpLoggedIn(tester, db: db);

    final context = tester.element(find.byType(Scaffold).first);
    openPropertyMap(context);
    await tester.pumpAndSettle();
    final points = [
      for (final layer in tester.widgetList<MarkerLayer>(
        find.byType(MarkerLayer),
      ))
        for (final m in layer.markers) m.point,
    ];
    expect(points, contains(const LatLng(31.4711, 74.4522)));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Lahore'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(listing.title).last);
    await tester.pumpAndSettle();
    expect(find.text('Exact location'), findsOneWidget);
  });
}
