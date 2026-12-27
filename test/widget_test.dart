import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/data/cities.dart';
import 'package:propmap/data/sample_properties.dart';
import 'package:propmap/models/property_model.dart';

void main() {
  group('Property model', () {
    Property withPrice(int price, PropertyPurpose purpose) => Property(
      id: 't',
      title: 'Test',
      city: 'Lahore',
      location: 'DHA',
      price: price,
      propertyType: PropertyType.house,
      purpose: purpose,
      bedrooms: 1,
      bathrooms: 1,
      area: '5 Marla',
      description: '',
      images: const ['x'],
      features: const [],
      ownerName: 'Test Owner',
      ownerPhone: '+92 300 0000000',
      listedDaysAgo: 1,
    );

    test('formats crore, lakh and rent prices in PKR', () {
      expect(
        withPrice(45000000, PropertyPurpose.buy).formattedPrice,
        'PKR 4.50 Crore',
      );
      expect(
        withPrice(8500000, PropertyPurpose.buy).formattedPrice,
        'PKR 85.00 Lakh',
      );
      expect(
        withPrice(150000, PropertyPurpose.rent).formattedPrice,
        'PKR 1.50 Lakh/month',
      );
      expect(
        withPrice(55000, PropertyPurpose.rent).formattedPrice,
        'PKR 55,000/month',
      );
    });
  });

  test('owner initials and listed label', () {
    final p = sampleProperties.first; // Ahmed Raza, 2 days
    expect(p.ownerInitials, 'AR');
    expect(p.listedLabel, 'Added 2 days ago');
  });

  group('Sample data', () {
    test('has at least 10 properties with unique ids', () {
      expect(sampleProperties.length, greaterThanOrEqualTo(10));
      final ids = sampleProperties.map((p) => p.id).toSet();
      expect(ids.length, sampleProperties.length);
    });

    test('covers all five required cities', () {
      final cities = sampleProperties.map((p) => p.city).toSet();
      expect(cities, containsAll(propertyCities));
    });

    test('every image path points to a real file (no broken images)', () {
      for (final p in sampleProperties) {
        for (final image in p.images) {
          expect(File(image).existsSync(), isTrue, reason: '${p.id}: $image');
        }
      }
    });

    test('plots use plot photos', () {
      for (final p in sampleProperties.where(
        (p) => p.propertyType == PropertyType.plot,
      )) {
        expect(p.image, contains('plot'), reason: p.id);
      }
    });

    test('every property has at least one image and feature', () {
      for (final p in sampleProperties) {
        expect(p.images, isNotEmpty, reason: p.id);
        expect(p.features, isNotEmpty, reason: p.id);
      }
    });
  });

  group('Firestore conversion', () {
    test('toMap then fromMap gives back the same listing', () {
      final now = DateTime(2026, 12, 19);
      for (final p in sampleProperties) {
        final map = p.toMap(
          listedAt: now.subtract(Duration(days: p.listedDaysAgo)),
        );
        final back = Property.fromMap(p.id, map, now: now);
        expect(back.title, p.title);
        expect(back.price, p.price);
        expect(back.propertyType, p.propertyType);
        expect(back.purpose, p.purpose);
        expect(back.images, p.images);
        expect(back.features, p.features);
        expect(back.listedDaysAgo, p.listedDaysAgo);
      }
    });

    test('missing fields get safe defaults', () {
      final p = Property.fromMap('x', {'title': 'Only a title'});
      expect(p.title, 'Only a title');
      expect(p.price, 0);
      expect(p.propertyType, PropertyType.house);
      expect(p.images, isEmpty);
      expect(p.listedLabel, 'Added today');
    });
  });
}
