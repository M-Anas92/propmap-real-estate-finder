import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/data/sample_properties.dart';
import 'package:propmap/models/property_model.dart';
import 'package:propmap/models/purchase_request_model.dart';
import 'package:propmap/models/search_filters.dart';
import 'package:propmap/models/user_model.dart';
import 'package:propmap/services/compare_service.dart';
import 'package:propmap/services/inquiry_service.dart';
import 'package:propmap/services/property_service.dart';
import 'package:propmap/services/purchase_request_service.dart';
import 'package:propmap/services/recently_viewed_service.dart';
import 'package:propmap/services/theme_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Listings loaded from the in-memory database, ready for the services.
Future<PropertyService> loadedProperties() async {
  final service = PropertyService(FakeDatabase());
  await service.load();
  return service;
}

Property byId(String id) => sampleProperties.firstWhere((p) => p.id == id);

void main() {
  group('Property comparison', () {
    test('adds one, then up to three properties', () async {
      final compare = CompareService(await loadedProperties());
      expect(compare.toggle('p1'), CompareResult.added);
      expect(compare.count, 1);
      expect(compare.toggle('p2'), CompareResult.added);
      expect(compare.toggle('p3'), CompareResult.added);
      expect(compare.properties.map((p) => p.id), ['p1', 'p2', 'p3']);
      expect(compare.isFull, isTrue);
    });

    test('the same property is never added twice', () async {
      final compare = CompareService(await loadedProperties());
      compare.toggle('p1');
      // Tapping Compare again on the same property removes it instead.
      expect(compare.toggle('p1'), CompareResult.removed);
      expect(compare.ids, isEmpty);
    });

    test('a fourth property is refused and nothing changes', () async {
      final compare = CompareService(await loadedProperties());
      for (final id in ['p1', 'p2', 'p3']) {
        compare.toggle(id);
      }
      expect(compare.toggle('p4'), CompareResult.full);
      expect(compare.ids, ['p1', 'p2', 'p3']);
    });

    test('remove and clear', () async {
      final compare = CompareService(await loadedProperties());
      for (final id in ['p1', 'p2', 'p3']) {
        compare.toggle(id);
      }
      compare.remove('p2');
      expect(compare.ids, ['p1', 'p3']);
      compare.clear();
      expect(compare.isEmpty, isTrue);
    });
  });

  group('Advanced filters', () {
    test('area text is converted to square feet', () {
      expect(byId('p1').areaSqFt, 2250); // 10 Marla
      expect(byId('p6').areaSqFt, 4500); // 1 Kanal
      expect(byId('p2').areaSqFt, 2100); // 2,100 sq ft
    });

    test('filter by city', () {
      final results = const SearchFilters(
        city: 'Lahore',
      ).apply(sampleProperties);
      expect(results, isNotEmpty);
      expect(results.every((p) => p.city == 'Lahore'), isTrue);
    });

    test('filter by price', () {
      final results = const SearchFilters(
        minPrice: 30000000,
        maxPrice: 40000000,
      ).apply(sampleProperties);
      expect(
        results.every((p) => p.price >= 30000000 && p.price <= 40000000),
        isTrue,
      );
      expect(results.map((p) => p.id).toSet(), {'p2', 'p3'});
    });

    test('filter by property type, including Commercial', () {
      final plots = const SearchFilters(
        type: PropertyType.plot,
      ).apply(sampleProperties);
      expect(plots.map((p) => p.id).toSet(), {'p7', 'p11'});

      final commercial = const SearchFilters(
        type: PropertyType.commercial,
      ).apply(sampleProperties);
      expect(commercial.map((p) => p.id), ['p14']); // the Buy one
    });

    test('filter by bedrooms and bathrooms (at least)', () {
      final results = const SearchFilters(
        minBedrooms: 5,
        minBathrooms: 5,
      ).apply(sampleProperties);
      expect(results, isNotEmpty);
      expect(results.every((p) => p.bedrooms >= 5 && p.bathrooms >= 5), isTrue);
    });

    test('filter by area range', () {
      final results = const SearchFilters(
        minAreaSqFt: 2200,
        maxAreaSqFt: 2300,
      ).apply(sampleProperties);
      expect(results.every((p) => p.areaSqFt == 2250), isTrue); // 10 Marla
      expect(results, isNotEmpty);
    });

    test('the brief example: Lahore + Buy + House + 5M–20M + 3+ beds', () {
      final results = const SearchFilters(
        city: 'Lahore',
        purpose: PropertyPurpose.buy,
        type: PropertyType.house,
        minPrice: 5000000,
        maxPrice: 20000000,
        minBedrooms: 3,
      ).apply(sampleProperties);
      for (final p in results) {
        expect(p.city, 'Lahore');
        expect(p.purpose, PropertyPurpose.buy);
        expect(p.propertyType, PropertyType.house);
        expect(p.price, inInclusiveRange(5000000, 20000000));
        expect(p.bedrooms, greaterThanOrEqualTo(3));
      }
      // Nothing in the sample data matches every filter at once.
      expect(results, isEmpty);
    });

    test('combining filters narrows the results', () {
      final all = const SearchFilters().apply(sampleProperties);
      final combined = const SearchFilters(
        city: 'Islamabad',
        minBedrooms: 4,
      ).apply(sampleProperties);
      expect(combined.length, lessThan(all.length));
      expect(combined.map((p) => p.id), ['p3']);
    });

    test('sorting', () {
      List<String> ids(SortOption sort) => SearchFilters(
        sort: sort,
      ).apply(sampleProperties).map((p) => p.id).toList();

      final low = SearchFilters(
        sort: SortOption.priceLow,
      ).apply(sampleProperties);
      for (var i = 1; i < low.length; i++) {
        expect(low[i].price, greaterThanOrEqualTo(low[i - 1].price));
      }
      final high = SearchFilters(
        sort: SortOption.priceHigh,
      ).apply(sampleProperties);
      expect(high.first.price, low.last.price);

      final largest = SearchFilters(
        sort: SortOption.largestArea,
      ).apply(sampleProperties);
      for (var i = 1; i < largest.length; i++) {
        expect(largest[i].areaSqFt, lessThanOrEqualTo(largest[i - 1].areaSqFt));
      }
      expect(ids(SortOption.newest).first, 'p8'); // listed today
    });

    test('active filter labels, and a fresh filter clears everything', () {
      const filters = SearchFilters(
        city: 'Lahore',
        type: PropertyType.house,
        minBedrooms: 3,
        minAreaSqFt: 1000,
      );
      expect(filters.activeLabels, ['Lahore', 'Houses', '3+ beds', 'Area']);
      expect(const SearchFilters().activeCount, 0);
    });

    test('empty results', () {
      expect(
        const SearchFilters(
          minBedrooms: 4,
          maxPrice: 1000,
        ).apply(sampleProperties),
        isEmpty,
      );
    });
  });

  group('Recently viewed', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('newest first, no duplicates, at most 10', () async {
      final history = RecentlyViewedService(await loadedProperties());
      await history.loadFor('uid-ali');

      await history.add('p1');
      await history.add('p2');
      await history.add('p1'); // opened again: moves to the top
      expect(history.views.map((v) => v.propertyId), ['p1', 'p2']);

      for (var i = 1; i <= 14; i++) {
        await history.add('p$i');
      }
      expect(history.views, hasLength(10));
      expect(history.views.first.propertyId, 'p14');
      expect(history.views.last.propertyId, 'p5');
    });

    test('is saved on the phone and restored after a restart', () async {
      final properties = await loadedProperties();
      final before = RecentlyViewedService(properties);
      await before.loadFor('uid-ali');
      await before.add('p3', at: DateTime(2026, 12, 1, 10, 30));
      await before.add('p5');

      // A new service = the app was restarted.
      final after = RecentlyViewedService(properties);
      await after.loadFor('uid-ali');
      expect(after.views.map((v) => v.propertyId), ['p5', 'p3']);
      expect(after.views.last.viewedAt, DateTime(2026, 12, 1, 10, 30));
      expect(after.properties.map((p) => p.title), [
        'Sea-Breeze Apartment',
        'Contemporary Corner House',
      ]);

      // Another account on the same phone has its own history.
      await after.loadFor('uid-sara');
      expect(after.views, isEmpty);
    });

    test('damaged saved data is ignored safely', () async {
      SharedPreferences.setMockInitialValues({
        'recently_viewed_uid-ali':
            '[{"id":"p1","at":"2026-12-01T10:00:00.000"},'
            '{"id":5},"junk",{"id":"p2","at":"not a date"}]',
      });
      final history = RecentlyViewedService(await loadedProperties());
      await history.loadFor('uid-ali');
      expect(history.views.map((v) => v.propertyId), ['p1']);

      SharedPreferences.setMockInitialValues({
        'recently_viewed_uid-ali': 'this is not json',
      });
      await history.loadFor('uid-ali');
      expect(history.views, isEmpty);
    });

    test('clear history', () async {
      final history = RecentlyViewedService(await loadedProperties());
      await history.loadFor('uid-ali');
      await history.add('p1');
      await history.clear();
      expect(history.views, isEmpty);
    });
  });

  group('Inquiries', () {
    test(
      'saved with property ID, date and Submitted status; reloads',
      () async {
        final db = FakeDatabase();
        final inquiries = InquiryService(db);
        await inquiries.loadFor('uid-ali');
        await inquiries.submit(
          property: byId('p2'),
          sender: const UserProfile(
            fullName: 'Ali Khan',
            email: 'ali.khan@mail.com',
            phone: '03001234567',
          ),
          message: 'Hello, I am interested in this property.',
        );
        expect(inquiries.inquiries.single.propertyId, 'p2');
        expect(inquiries.inquiries.single.status, 'Submitted');

        // "Restart": a new service reads the saved inquiries again.
        final again = InquiryService(db);
        await again.loadFor('uid-ali');
        expect(
          again.inquiries.single.propertyTitle,
          'Hillside Luxury Apartment',
        );
      },
    );
  });

  group('Buy / Rent requests', () {
    PurchaseRequest request(String propertyId) => PurchaseRequest(
      id: '',
      propertyId: propertyId,
      propertyTitle: 'Test',
      purpose: PropertyPurpose.buy,
      listedPrice: 45000000,
      offerPrice: 44000000,
      paymentPlan: PaymentPlan.installments,
      visitDate: DateTime(2026, 12, 24),
      fullName: 'Ali Khan',
      phone: '03001234567',
      note: '',
      createdAt: DateTime(2026, 12, 19),
    );

    test('submit, block a second pending request, cancel', () async {
      final db = FakeDatabase();
      final requests = PurchaseRequestService(db);
      await requests.loadFor('uid-ali');

      final saved = await requests.submit(request('p1'));
      expect(saved.status, 'Pending');
      expect(requests.activeFor('p1'), isNotNull);

      await expectLater(requests.submit(request('p1')), throwsStateError);

      await requests.cancel(saved.id);
      expect(requests.requests.single.status, 'Cancelled');
      expect(requests.activeFor('p1'), isNull);

      // After cancelling, a new request for the same property is allowed.
      await requests.submit(request('p1'));
      final again = PurchaseRequestService(db);
      await again.loadFor('uid-ali');
      expect(again.requests, hasLength(2));
    });

    test('payment plans depend on buy or rent', () {
      expect(PaymentPlanLabel.optionsFor(PropertyPurpose.rent), [
        PaymentPlan.monthlyRent,
      ]);
      expect(
        PaymentPlanLabel.optionsFor(PropertyPurpose.buy),
        contains(PaymentPlan.bankFinancing),
      );
    });
  });

  group('Theme', () {
    test('dark mode is saved and restored after a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final theme = ThemeService();
      await theme.load();
      expect(theme.mode, ThemeMode.light); // default

      await theme.setDark(true);
      final restarted = ThemeService();
      await restarted.load();
      expect(restarted.mode, ThemeMode.dark);
    });
  });
}
