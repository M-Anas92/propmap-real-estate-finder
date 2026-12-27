import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/models/listing_draft.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/models/purchase_request_model.dart';
import 'package:propmap/models/user_model.dart';
import 'package:propmap/screens/property_details/property_details_screen.dart';
import 'package:propmap/screens/seller/listing_form_screen.dart';
import 'package:propmap/screens/seller/seller_dashboard_screen.dart';
import 'package:propmap/screens/seller/seller_navigation.dart';
import 'package:propmap/widgets/property_card.dart';

import 'fakes.dart';
import 'test_helpers.dart';

/// Starts the app signed in as [testUser] with "Seller" chosen on the role
/// screen, so it opens the Seller panel.
Future<TestApp> pumpSeller(WidgetTester tester, {FakeDatabase? db}) async {
  final app = await pumpPropMap(
    tester,
    signedIn: testUser,
    db: db,
    saved: {'account_role': 'seller'},
  );
  await tester.pump(const Duration(milliseconds: 2300));
  await tester.pumpAndSettle();
  return app;
}

/// A database where Ali (testUser) has published one listing.
Future<(FakeDatabase, Property)> dbWithListing({
  PropertyStatus status = PropertyStatus.active,
}) async {
  final db = FakeDatabase();
  final listing = await db.publishProperty(
    uid: testUser.uid,
    seller: testUserRecord.profile,
    draft: ListingDraft(
      title: 'Modern Family Villa',
      description: 'Five-bedroom villa with a private lawn.',
      purpose: PropertyPurpose.buy,
      propertyType: PropertyType.house,
      city: 'Lahore',
      location: 'DHA Phase 6',
      address: '12, Block K',
      price: 45000000,
      area: '10 Marla',
      bedrooms: 5,
      bathrooms: 6,
      features: const ['Covered parking'],
    ),
  );
  if (status != PropertyStatus.active) {
    await db.setPropertyStatus(listing.id, status);
  }
  return (db, db.properties.first);
}

Future<void> addOffer(FakeDatabase db, Property p) => db.submitPurchaseRequest(
  'uid-buyer',
  PurchaseRequest(
    id: '',
    propertyId: p.id,
    propertyTitle: p.title,
    purpose: p.purpose,
    listedPrice: p.price,
    offerPrice: 43000000,
    paymentPlan: PaymentPlan.fullPayment,
    visitDate: DateTime(2027, 1, 5),
    fullName: 'Ayesha Khan',
    phone: '03001112222',
    note: 'I can proceed this month.',
    createdAt: DateTime(2026, 12, 20),
    sellerId: p.ownerId,
  ),
);

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('role screen → Seller → sign in opens the Seller panel', (
    tester,
  ) async {
    final app = await pumpPropMap(tester);
    app.auth.accounts['ali.khan@mail.com'] = 'secret123';
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('How will you use PropMap?'), findsOneWidget);
    await tester.tap(find.text('Seller'));
    await tester.pumpAndSettle();
    expect(find.text('Continue as Seller'), findsOneWidget);
    expect(find.text('Seller panel'), findsOneWidget);

    await tester.tap(find.text('Continue as Seller'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back!'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'ali.khan@mail.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(SellerDashboardScreen), findsOneWidget);
    expect(find.text('Listing overview'), findsOneWidget);
    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.text('Featured Properties'), findsNothing); // not buyer Home
  });

  testWidgets('a signed-in seller reopens straight into the Seller panel', (
    tester,
  ) async {
    final (db, _) = await dbWithListing();
    await addOffer(db, db.properties.first);
    await pumpSeller(tester, db: db);

    expect(find.textContaining('Welcome back, Ali'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    // The pending offer shows under Recent purchase requests.
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('Pending'), findsWidgets);
  });

  testWidgets('Add property shows the validation state', (tester) async {
    await pumpSeller(tester);
    await tester.tap(find.text('Add Property'));
    await tester.pumpAndSettle();
    expect(
      find.text('Create a listing for Buyer Home and Search.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Publish Property'));
    await tester.pumpAndSettle();
    expect(find.text('Check the fields below'), findsOneWidget);
    expect(find.text('Enter a property title.'), findsOneWidget);
    expect(find.text('Select at least one photo.'), findsOneWidget);
  });

  testWidgets('publishing a listing shows it to the seller and to buyers', (
    tester,
  ) async {
    final app = await pumpSeller(tester);
    final context = tester.element(find.byType(SellerDashboardScreen));
    // Opened like the app does, so "Back to My Properties" can switch tabs.
    SellerNav.push(
      context,
      ListingFormScreen(
        pickPhotos: () async => [
          Uint8List.fromList([1, 2, 3]),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Garden Court House');
    await tester.enterText(fields.at(1), 'Bright corner house near a park.');
    await tester.enterText(fields.at(2), 'Bahria Town');
    await tester.enterText(fields.at(3), '7, Street 4, Bahria Town');
    await tester.enterText(fields.at(4), '32000000');
    await tester.enterText(fields.at(5), '8 Marla');

    final city = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(city);
    await tester.pumpAndSettle();
    await tester.tap(city);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lahore').last);
    await tester.pumpAndSettle();

    final gallery = find.text('Select from gallery');
    await tester.ensureVisible(gallery);
    await tester.tap(gallery);
    await tester.pumpAndSettle();
    expect(find.text('Cover'), findsOneWidget);

    await tester.tap(find.text('Publish Property'));
    await tester.pumpAndSettle();

    expect(find.text('Property published'), findsOneWidget);
    final saved = app.db.properties.first;
    expect(saved.title, 'Garden Court House');
    expect(saved.ownerId, testUser.uid);
    expect(saved.price, 32000000);
    expect(saved.city, 'Lahore');
    expect(saved.images.single, startsWith('photo:'));
    // The buyer app reads the same listings.
    expect(app.services.properties.byId(saved.id), isNotNull);

    await tester.tap(find.text('Back to My Properties'));
    await tester.pumpAndSettle();
    expect(find.text('Garden Court House'), findsOneWidget);
    expect(find.text('All · 1'), findsOneWidget);
  });

  testWidgets('mark as Sold from the listing details', (tester) async {
    final (db, listing) = await dbWithListing();
    final app = await pumpSeller(tester, db: db);
    await tapTab(tester, 'Listings');
    await tester.tap(find.text('Modern Family Villa'));
    await tester.pumpAndSettle();
    expect(find.text('About this home'), findsOneWidget);

    await tester.tap(find.text('Manage availability'));
    await tester.pumpAndSettle();
    expect(find.text('Listing actions'), findsOneWidget);
    await tester.tap(find.text('Mark as Sold'));
    await tester.pumpAndSettle();
    expect(find.text('Mark as sold?'), findsOneWidget);
    expect(find.text('Updates buyer availability'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Mark as Sold'));
    await tester.pumpAndSettle();

    expect(
      app.services.properties.byId(listing.id)!.status,
      PropertyStatus.sold,
    );
    expect(find.text('Sold'), findsWidgets);
  });

  testWidgets('accept a purchase request', (tester) async {
    final (db, listing) = await dbWithListing();
    await addOffer(db, listing);
    await pumpSeller(tester, db: db);
    await tapTab(tester, 'Requests');
    expect(find.text('Buyer: Ayesha Khan'), findsOneWidget);

    await tester.tap(find.text('Buyer: Ayesha Khan'));
    await tester.pumpAndSettle();
    expect(find.text('Review purchase request'), findsOneWidget);

    await tester.tap(find.text('Accept Request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(find.text('Request accepted'), findsOneWidget);
    expect(find.text('Listing is still Active'), findsOneWidget);
    expect(find.text('Accept Request'), findsNothing);
    final buyerView = await db.loadPurchaseRequests('uid-buyer');
    expect(buyerView.single.status, PurchaseRequest.accepted);
  });

  testWidgets('mark a buyer inquiry Reviewed', (tester) async {
    final (db, listing) = await dbWithListing();
    await db.sendEnquiry(
      uid: 'uid-buyer',
      sender: const UserProfile(
        fullName: 'Sana Malik',
        email: 'sana@mail.com',
        phone: '03005550148',
      ),
      property: listing,
      message: 'Is the villa furnished? I would like a viewing.',
    );
    await pumpSeller(tester, db: db);
    await tapTab(tester, 'Inquiries');
    expect(find.text('Sana Malik'), findsOneWidget);
    expect(find.text('New'), findsWidgets);

    await tester.tap(find.text('Sana Malik'));
    await tester.pumpAndSettle();
    expect(find.text('Inquiry from Sana'), findsOneWidget);
    await tester.tap(find.text('Mark as Reviewed'));
    await tester.pumpAndSettle();

    expect(find.text('Marked as reviewed'), findsOneWidget);
    expect(find.text('Mark as Reviewed'), findsNothing);
    expect(find.text('Mark as Responded'), findsOneWidget);
  });

  testWidgets('seller logout returns to the role screen', (tester) async {
    final app = await pumpSeller(tester);
    await tapTab(tester, 'Profile');
    expect(find.textContaining('Seller · SLR-'), findsOneWidget);

    final logout = find.text('Logout');
    await tester.scrollUntilVisible(
      logout,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Logout'));
    await tester.pumpAndSettle();

    expect(find.text('How will you use PropMap?'), findsOneWidget);
    expect(app.authService.isLoggedIn, isFalse);
  });

  testWidgets('buyers see a sold listing but cannot send a request', (
    tester,
  ) async {
    final (db, listing) = await dbWithListing(status: PropertyStatus.sold);
    await pumpLoggedIn(tester, db: db); // buyer app (no role saved)

    final card = find.ancestor(
      of: find.text('Modern Family Villa'),
      matching: find.byType(PropertyCard),
    );
    expect(card, findsWidgets);
    final button = tester.widget<FilledButton>(
      find.descendant(
        of: card.first,
        matching: find.widgetWithText(FilledButton, 'Sold'),
      ),
    );
    expect(button.onPressed, isNull); // disabled

    final context = tester.element(card.first);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PropertyDetailsScreen(property: listing),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('This property has been sold'), findsOneWidget);
    expect(find.text('Purchase request unavailable'), findsOneWidget);
    expect(find.text('Contact Owner'), findsNothing);
  });
}
