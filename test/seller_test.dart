import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/models/inquiry_model.dart';
import 'package:propmap/models/listing_draft.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/models/purchase_request_model.dart';
import 'package:propmap/models/user_model.dart';
import 'package:propmap/services/property_service.dart';
import 'package:propmap/services/role_service.dart';
import 'package:propmap/services/seller_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

const sellerUid = 'uid-seller';
const buyerUid = 'uid-buyer';

const sellerProfile = UserProfile(
  fullName: 'Muhammad Anas',
  email: 'anas@mail.com',
  phone: '03001234567',
);

ListingDraft draft({
  String title = 'Modern Family Villa',
  PropertyPurpose purpose = PropertyPurpose.buy,
  int price = 45000000,
}) => ListingDraft(
  title: title,
  description: 'Five-bedroom villa with a private lawn.',
  purpose: purpose,
  propertyType: PropertyType.house,
  city: 'Lahore',
  location: 'DHA Phase 6',
  address: '12, Block K, DHA Phase 6',
  price: price,
  area: '10 Marla',
  bedrooms: 5,
  bathrooms: 6,
  features: const ['Covered parking'],
  newPhotos: [
    Uint8List.fromList([1, 2, 3]),
  ],
);

PurchaseRequest offerFor(Property p, {int offer = 43000000}) =>
    PurchaseRequest(
      id: '',
      propertyId: p.id,
      propertyTitle: p.title,
      purpose: p.purpose,
      listedPrice: p.price,
      offerPrice: offer,
      paymentPlan: PaymentPlan.fullPayment,
      visitDate: DateTime(2027, 1, 5),
      fullName: 'Ayesha Khan',
      phone: '03001112222',
      note: 'I can proceed this month.',
      createdAt: DateTime(2026, 12, 20),
      sellerId: p.ownerId,
    );

/// A seller with one published listing, and the services around it.
class SellerSetup {
  final FakeDatabase db = FakeDatabase();
  late final PropertyService properties = PropertyService(db);
  late final SellerService seller = SellerService(db, properties);
  late Property listing;

  Future<void> start() async {
    await properties.load();
    await seller.loadFor(sellerUid);
    listing = await seller.publish(draft(), sellerProfile);
  }
}

void main() {
  group('RoleService', () {
    test('defaults to Buyer and remembers Seller on this device', () async {
      SharedPreferences.setMockInitialValues({});
      final role = RoleService();
      await role.load();
      expect(role.role, AccountRole.buyer);

      await role.setRole(AccountRole.seller);
      final again = RoleService();
      await again.load();
      expect(again.isSeller, isTrue);
    });
  });

  group('Models', () {
    test('starter listings without seller fields stay Active', () {
      final p = Property.fromMap('p1', {'title': 'Villa', 'price': 10});
      expect(p.ownerId, isNull);
      expect(p.status, PropertyStatus.active);
      expect(p.isAvailable, isTrue);
      expect(p.isOwnedBy('anyone'), isFalse);
    });

    test('seller listings read owner, status, code and address', () {
      final p = Property.fromMap('x', {
        'ownerId': sellerUid,
        'status': 'sold',
        'code': 'PM-1043',
        'address': '12, Block K',
      });
      expect(p.isOwnedBy(sellerUid), isTrue);
      expect(p.status.label, 'Sold');
      expect(p.isAvailable, isFalse);
      expect(p.code, 'PM-1043');
      expect(p.address, '12, Block K');
    });

    test('short codes are 4 stable digits', () {
      expect(shortCode('abc'), shortCode('abc'));
      expect(shortCode('abc'), hasLength(4));
      final request = offerFor(sampleListing).copyWith(id: 'req-9');
      expect(request.code, startsWith('PR-'));
      expect(request.sellerId, sellerUid);
    });

    test('a new inquiry is "New" for the seller', () {
      final q = Inquiry(
        id: 'i1',
        propertyId: 'p',
        propertyTitle: 'Villa',
        senderName: 'Sana',
        senderEmail: 's@mail.com',
        senderPhone: '',
        message: 'Is it furnished?',
        createdAt: DateTime(2026),
      );
      expect(q.sellerStatus, 'New');
      expect(q.copyWith(status: Inquiry.reviewed).sellerStatus, 'Reviewed');
    });
  });

  group('SellerService', () {
    test('a published listing is the seller\'s and buyers see it', () async {
      final s = SellerSetup();
      await s.start();

      expect(s.listing.ownerId, sellerUid);
      expect(s.listing.status, PropertyStatus.active);
      expect(s.listing.code, startsWith('PM-'));
      expect(s.listing.images.single, startsWith('photo:'));
      expect(s.seller.listings.map((p) => p.id), [s.listing.id]);
      // Buyer Home / Search read the same PropertyService.
      expect(s.properties.byId(s.listing.id), isNotNull);

      // Starter listings are not the seller's.
      expect(s.seller.count(ListingFilter.all), 1);
    });

    test('a pending offer makes the listing "Under Offer"', () async {
      final s = SellerSetup();
      await s.start();
      await s.db.submitPurchaseRequest(buyerUid, offerFor(s.listing));
      await s.seller.reload();

      expect(s.seller.requests, hasLength(1));
      expect(s.seller.statusLabel(s.listing), 'Under Offer');
      expect(s.seller.count(ListingFilter.underOffer), 1);
      expect(s.seller.count(ListingFilter.active), 0);
    });

    test('accept and reject; a decided request cannot change', () async {
      final s = SellerSetup();
      await s.start();
      await s.db.submitPurchaseRequest(buyerUid, offerFor(s.listing));
      await s.db.submitPurchaseRequest(buyerUid, offerFor(s.listing));
      await s.seller.reload();

      final first = s.seller.requests[0];
      final second = s.seller.requests[1];
      await s.seller.decide(first, accept: true);
      await s.seller.decide(second, accept: false);

      expect(s.seller.request(first.id)!.status, PurchaseRequest.accepted);
      expect(s.seller.request(second.id)!.status, PurchaseRequest.rejected);
      // The buyer sees the same status in My Requests.
      final buyerList = await s.db.loadPurchaseRequests(buyerUid);
      expect(
        buyerList.map((r) => r.status),
        containsAll([PurchaseRequest.accepted, PurchaseRequest.rejected]),
      );
      // Accepting is not a sale.
      expect(s.seller.listing(s.listing.id)!.status, PropertyStatus.active);

      expect(
        () => s.seller.decide(s.seller.request(first.id)!, accept: false),
        throwsStateError,
      );
    });

    test('marking Sold makes pending offers Unavailable', () async {
      final s = SellerSetup();
      await s.start();
      await s.db.submitPurchaseRequest(buyerUid, offerFor(s.listing));
      await s.seller.reload();

      await s.seller.setAvailability(s.listing, PropertyStatus.sold);

      final sold = s.properties.byId(s.listing.id)!;
      expect(sold.status, PropertyStatus.sold);
      expect(sold.isAvailable, isFalse);
      expect(s.seller.requests.single.status, PurchaseRequest.unavailable);
      expect(s.seller.count(ListingFilter.sold), 1);
      final buyerList = await s.db.loadPurchaseRequests(buyerUid);
      expect(buyerList.single.status, PurchaseRequest.unavailable);
    });

    test('editing keeps the code and status and replaces the listing', () async {
      final s = SellerSetup();
      await s.start();
      final edited = await s.seller.update(
        s.listing,
        draft(title: 'Renovated Villa', price: 50000000).copyWithPhotos(
          kept: s.listing.images,
        ),
      );
      expect(edited.code, s.listing.code);
      expect(edited.title, 'Renovated Villa');
      expect(edited.images, s.listing.images);
      expect(s.properties.byId(s.listing.id)!.price, 50000000);
      expect(s.seller.listings, hasLength(1));
    });

    test('deleting removes it for buyers and closes pending offers', () async {
      final s = SellerSetup();
      await s.start();
      await s.db.submitPurchaseRequest(buyerUid, offerFor(s.listing));
      await s.seller.reload();

      await s.seller.delete(s.listing);
      expect(s.properties.byId(s.listing.id), isNull);
      expect(s.seller.listings, isEmpty);
      final buyerList = await s.db.loadPurchaseRequests(buyerUid);
      expect(buyerList.single.status, PurchaseRequest.unavailable);
    });

    test('inquiries about the listing reach the seller', () async {
      final s = SellerSetup();
      await s.start();
      await s.db.sendEnquiry(
        uid: buyerUid,
        sender: const UserProfile(
          fullName: 'Sana Malik',
          email: 'sana@mail.com',
          phone: '',
        ),
        property: s.listing,
        message: 'Is covered parking included?',
      );
      // A message about a starter listing does not.
      await s.db.sendEnquiry(
        uid: buyerUid,
        sender: sellerProfile,
        property: s.properties.properties.last,
        message: 'Question about a starter listing.',
      );
      await s.seller.reload();

      expect(s.seller.inquiries, hasLength(1));
      expect(s.seller.newInquiryCount, 1);
      await s.seller.setInquiryStatus(
        s.seller.inquiries.single,
        Inquiry.responded,
      );
      expect(s.seller.inquiries.single.status, Inquiry.responded);
      expect(s.seller.newInquiryCount, 0);
      final buyerView = await s.db.loadInquiries(buyerUid);
      expect(
        buyerView.firstWhere((q) => q.propertyId == s.listing.id).status,
        Inquiry.responded,
      );
    });

    test('signing out forgets the seller data', () async {
      final s = SellerSetup();
      await s.start();
      await s.db.submitPurchaseRequest(buyerUid, offerFor(s.listing));
      await s.seller.reload();
      await s.seller.loadFor(null);
      expect(s.seller.requests, isEmpty);
      expect(s.seller.listings, isEmpty);
    });
  });
}

final sampleListing = Property(
  id: 'p-seller',
  title: 'Villa',
  city: 'Lahore',
  location: 'DHA',
  price: 1000,
  propertyType: PropertyType.house,
  purpose: PropertyPurpose.buy,
  bedrooms: 1,
  bathrooms: 1,
  area: '5 Marla',
  description: '',
  images: const [],
  features: const [],
  ownerName: 'Seller',
  ownerPhone: '',
  listedDaysAgo: 0,
  ownerId: sellerUid,
);

extension on ListingDraft {
  ListingDraft copyWithPhotos({required List<String> kept}) => ListingDraft(
    title: title,
    description: description,
    purpose: purpose,
    propertyType: propertyType,
    city: city,
    location: location,
    address: address,
    price: price,
    area: area,
    bedrooms: bedrooms,
    bathrooms: bathrooms,
    features: features,
    keptPhotos: kept,
  );
}
