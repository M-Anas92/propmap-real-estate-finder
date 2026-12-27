import 'dart:typed_data';

import 'property_model.dart';

/// What a seller types in the Add / Edit property form, before it is saved.
///
/// [keptPhotos] are photos the listing already has (`photo:<id>` or asset
/// paths) and that the seller did not remove; [newPhotos] are pictures just
/// chosen from the gallery, already made smaller (see ListingFormScreen).
class ListingDraft {
  final String title;
  final String description;
  final PropertyPurpose purpose;
  final PropertyType propertyType;
  final String city;
  final String location;
  final String address;
  final int price;
  final String area;
  final int bedrooms;
  final int bathrooms;
  final List<String> features;

  /// Exact map pin (optional); both null = no pin, the map shows the area.
  final double? latitude;
  final double? longitude;

  final List<String> keptPhotos;
  final List<Uint8List> newPhotos;

  const ListingDraft({
    required this.title,
    required this.description,
    required this.purpose,
    required this.propertyType,
    required this.city,
    required this.location,
    required this.address,
    required this.price,
    required this.area,
    required this.bedrooms,
    required this.bathrooms,
    required this.features,
    this.latitude,
    this.longitude,
    this.keptPhotos = const [],
    this.newPhotos = const [],
  });

  /// The fields saved in the property document (photos are added by the
  /// database, which knows their new IDs).
  Map<String, Object?> fields() => {
    'title': title.trim(),
    'description': description.trim(),
    'purpose': purpose.name,
    'propertyType': propertyType.name,
    'city': city,
    'location': location.trim(),
    'address': address.trim(),
    'price': price,
    'area': area.trim(),
    'bedrooms': bedrooms,
    'bathrooms': bathrooms,
    'features': features,
    // Always written, so removing the pin on Edit clears it (null).
    'latitude': latitude,
    'longitude': longitude,
  };

  /// Builds the listing as buyers will see it.
  Property toProperty({
    required String id,
    required List<String> images,
    required String ownerId,
    required String ownerName,
    required String ownerPhone,
    required String code,
    PropertyStatus status = PropertyStatus.active,
    int listedDaysAgo = 0,
  }) => Property(
    id: id,
    title: title.trim(),
    city: city,
    location: location.trim(),
    price: price,
    propertyType: propertyType,
    purpose: purpose,
    bedrooms: bedrooms,
    bathrooms: bathrooms,
    area: area.trim(),
    description: description.trim(),
    images: images,
    features: features,
    ownerName: ownerName,
    ownerPhone: ownerPhone,
    listedDaysAgo: listedDaysAgo,
    ownerId: ownerId,
    status: status,
    code: code,
    address: address.trim(),
    latitude: latitude,
    longitude: longitude,
  );
}
