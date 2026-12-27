import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/data/sample_properties.dart';
import 'package:propmap/models/chat_model.dart';
import 'package:propmap/models/listing_draft.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/models/user_model.dart';
import 'package:propmap/screens/chat/chat_screen.dart';
import 'package:propmap/screens/property_details/property_details_screen.dart';
import 'package:propmap/services/chat_service.dart';
import 'package:propmap/widgets/property_card.dart';

import 'fakes.dart';
import 'test_helpers.dart';

const sellerUid = 'uid-seller';

const sellerProfile = UserProfile(
  fullName: 'Muhammad Anas',
  email: 'anas@mail.com',
  phone: '03001234567',
);

/// A database with one listing published by another account (the seller).
Future<(FakeDatabase, Property)> dbWithSellerListing() async {
  final db = FakeDatabase();
  final listing = await db.publishProperty(
    uid: sellerUid,
    seller: sellerProfile,
    draft: ListingDraft(
      title: 'Margalla View Apartment',
      description: 'Bright apartment with a mountain view.',
      purpose: PropertyPurpose.rent,
      propertyType: PropertyType.apartment,
      city: 'Islamabad',
      location: 'F-11',
      address: 'Street 4, F-11/2',
      price: 85000,
      area: '1,200 sq ft',
      bedrooms: 2,
      bathrooms: 2,
      features: const ['Lift'],
    ),
  );
  return (db, listing);
}

Future<void> openDetails(WidgetTester tester, Property property) async {
  final context = tester.element(find.byType(PropertyCard).first);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PropertyDetailsScreen(property: property),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> sendText(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.pump();
  await tester.tap(find.byTooltip('Send'));
  await tester.pumpAndSettle();
}

void main() {
  group('ChatService', () {
    late FakeDatabase db;
    late Property listing;
    late ChatService buyer;
    late ChatService seller;

    setUp(() async {
      (db, listing) = await dbWithSellerListing();
      buyer = ChatService(db)..loadFor(testUser.uid);
      seller = ChatService(db)..loadFor(sellerUid);
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() {
      buyer.dispose();
      seller.dispose();
    });

    test('chat is offered only for listings of another seller account', () {
      expect(buyer.canChatAbout(listing), isTrue);
      expect(buyer.canChatAbout(sampleProperties.first), isFalse); // starter
      expect(seller.canChatAbout(listing), isFalse); // own listing
      expect(
        () => buyer.openWithSeller(sampleProperties.first, 'Ali Khan'),
        throwsStateError,
      );
    });

    test('one conversation per buyer and listing', () async {
      final first = await buyer.openWithSeller(listing, 'Ali Khan');
      final again = await buyer.openWithSeller(listing, 'Ali Khan');
      expect(again.id, first.id);
      expect(first.id, ChatThread.idFor(listing.id, testUser.uid));
      expect(db.chats.length, 1);
      expect(first.sellerName, 'Muhammad Anas');
    });

    test('a message reaches the seller as unread until opened', () async {
      final thread = await buyer.openWithSeller(listing, 'Ali Khan');
      await buyer.send(thread, '  Is the apartment still available?  ');
      await Future<void>.delayed(Duration.zero);

      expect(db.messages[thread.id]!.single.text,
          'Is the apartment still available?'); // trimmed
      expect(buyer.unreadCount(seller: false), 0); // own message
      expect(seller.unreadCount(seller: true), 1);
      expect(seller.threadsAs(seller: false), isEmpty);

      final forSeller = seller.thread(thread.id)!;
      expect(forSeller.otherName(sellerUid), 'Ali Khan');
      expect(forSeller.otherRole(sellerUid), 'Buyer');
      await seller.markRead(forSeller);
      await Future<void>.delayed(Duration.zero);
      expect(seller.unreadCount(seller: true), 0);

      await seller.send(forSeller, 'Yes, you can visit on Saturday.');
      await Future<void>.delayed(Duration.zero);
      expect(buyer.unreadCount(seller: false), 1);
      expect(buyer.threadsAs(seller: false).single.lastMessage,
          'Yes, you can visit on Saturday.');
    });

    test('empty and too long messages are refused', () async {
      final thread = await buyer.openWithSeller(listing, 'Ali Khan');
      expect(() => buyer.send(thread, '   '), throwsArgumentError);
      expect(
        () => buyer.send(thread, 'a' * (ChatMessage.maxLength + 1)),
        throwsArgumentError,
      );
      expect(db.messages[thread.id], isNull);
    });

    test('signing out forgets the conversations', () async {
      await buyer.openWithSeller(listing, 'Ali Khan');
      buyer.loadFor(null);
      expect(buyer.threadsAs(seller: false), isEmpty);
      expect(buyer.unreadCount(seller: false), 0);
    });
  });

  testWidgets('buyer chats with the seller from the property page', (
    tester,
  ) async {
    final (db, listing) = await dbWithSellerListing();
    await pumpLoggedIn(tester, db: db);

    // The Messages tab is in the buyer navigation and starts empty.
    await tester.tap(find.text('Messages').last);
    await tester.pumpAndSettle();
    expect(find.text('No messages yet'), findsOneWidget);
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();

    await openDetails(tester, listing);
    await tester.tap(find.byTooltip('Chat with seller'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Muhammad Anas'), findsOneWidget);
    expect(find.text('Say hello to Muhammad Anas'), findsOneWidget);

    await sendText(tester, 'Is the apartment still available?');
    expect(find.text('Is the apartment still available?'), findsOneWidget);
    expect(db.messages.values.single.single.senderId, testUser.uid);

    // Back on the Messages tab the conversation is listed.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Messages').last);
    await tester.pumpAndSettle();
    expect(find.text('Margalla View Apartment'), findsOneWidget);
    expect(find.text('You: Is the apartment still available?'), findsOneWidget);
  });

  testWidgets('starter listings have no chat button', (tester) async {
    await pumpLoggedIn(tester);
    await openDetails(tester, sampleProperties.first);
    expect(find.byTooltip('Chat with seller'), findsNothing);
    expect(find.text('Contact Owner'), findsOneWidget);
  });

  testWidgets('seller sees the unread badge, opens the chat and replies', (
    tester,
  ) async {
    // Ali (testUser) is the seller here; a buyer has written to him.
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
    final thread = await db.openChat(
      property: listing,
      buyerId: 'uid-buyer',
      buyerName: 'Ayesha Khan',
    );
    await db.sendMessage(
      thread: thread,
      senderId: 'uid-buyer',
      text: 'Can I visit this weekend?',
    );

    await pumpPropMap(
      tester,
      signedIn: testUser,
      db: db,
      saved: {'account_role': 'seller'},
    );
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();

    // Badge "1" on the Messages tab.
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsOneWidget,
    );
    await tester.tap(find.text('Messages').last);
    await tester.pumpAndSettle();
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('1 new'), findsOneWidget);

    await tester.tap(find.text('Can I visit this weekend?'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('Buyer'), findsOneWidget);

    await sendText(tester, 'Yes, Saturday at 11 AM works.');
    expect(find.text('Yes, Saturday at 11 AM works.'), findsOneWidget);
    expect(db.messages[thread.id]!.last.senderId, testUser.uid);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 new'), findsNothing); // read now
    expect(
      find.descendant(of: find.byType(Badge), matching: find.text('1')),
      findsNothing,
    );
    expect(find.text('You: Yes, Saturday at 11 AM works.'), findsOneWidget);
  });

  testWidgets('seller starts a chat from a buyer inquiry', (tester) async {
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
    await db.sendEnquiry(
      uid: 'uid-buyer',
      sender: const UserProfile(
        fullName: 'Ayesha Khan',
        email: 'ayesha@mail.com',
        phone: '03001112222',
      ),
      property: listing,
      message: 'Is the price negotiable?',
    );

    await pumpPropMap(
      tester,
      signedIn: testUser,
      db: db,
      saved: {'account_role': 'seller'},
    );
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Inquiries').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Is the price negotiable?'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Message Ayesha'));
    await tester.tap(find.text('Message Ayesha'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(db.chats.values.single.buyerId, 'uid-buyer');
    expect(db.chats.values.single.buyerName, 'Ayesha Khan');
  });
}
