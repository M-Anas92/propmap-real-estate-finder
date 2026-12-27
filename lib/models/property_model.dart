import '../utils/price_formatter.dart';

/// Is the property for sale or for rent?
enum PropertyPurpose { buy, rent }

/// Property categories. Home shows the first three (as in Figma);
/// Search can also filter Commercial listings (offices, shops).
enum PropertyType { house, apartment, plot, commercial }

/// Availability of a listing, set by its seller.
/// "Under Offer" is not stored: it means an active listing that has a
/// pending purchase request (see SellerService).
enum PropertyStatus { active, sold, rented }

extension PropertyStatusLabel on PropertyStatus {
  String get label {
    switch (this) {
      case PropertyStatus.active:
        return 'Active';
      case PropertyStatus.sold:
        return 'Sold';
      case PropertyStatus.rented:
        return 'Rented';
    }
  }
}

/// Readable labels for the enums, used in the UI.
extension PropertyTypeLabel on PropertyType {
  String get label {
    switch (this) {
      case PropertyType.house:
        return 'House';
      case PropertyType.apartment:
        return 'Apartment';
      case PropertyType.plot:
        return 'Plot';
      case PropertyType.commercial:
        return 'Commercial';
    }
  }

  /// Plural label for category chips, e.g. "Houses".
  String get pluralLabel =>
      this == PropertyType.commercial ? 'Commercial' : '${label}s';

  /// The categories on the Home screen (the Figma design shows three).
  static const List<PropertyType> homeCategories = [
    PropertyType.house,
    PropertyType.apartment,
    PropertyType.plot,
  ];
}

/// One property listing.
///
/// This class only holds data. It knows nothing about screens or widgets,
/// so the same object can be shown on Home, Search, Details and Favorites.
class Property {
  final String id;
  final String title;
  final String city;
  final String location; // area / society, e.g. "DHA Phase 6"
  final int price; // full amount in PKR, e.g. 45000000
  final PropertyType propertyType;
  final PropertyPurpose purpose;
  final int bedrooms; // 0 for plots
  final int bathrooms; // 0 for plots
  final String area; // e.g. "10 Marla", "1 Kanal", "1,200 sq ft"
  final String description;
  final List<String> images; // asset paths; the first one is the cover image
  final List<String> features;
  final String ownerName;
  final String ownerPhone; // sample number shown in the Contact Owner sheet
  final int listedDaysAgo; // "Added 2 days ago"

  // Seller listings (Seller panel). Starter listings have no owner.
  final String? ownerId; // Firebase uid of the seller who published it
  final PropertyStatus status; // Active, Sold or Rented
  final String code; // short reference shown to sellers, e.g. "PM-1043"
  final String address; // full street address, e.g. "12, Block K"

  // Exact map pin dropped by the seller (optional). Without it the map
  // shows the listing's area instead (see PropertyLocations).
  final double? latitude;
  final double? longitude;

  const Property({
    required this.id,
    required this.title,
    required this.city,
    required this.location,
    required this.price,
    required this.propertyType,
    required this.purpose,
    required this.bedrooms,
    required this.bathrooms,
    required this.area,
    required this.description,
    required this.images,
    required this.features,
    required this.ownerName,
    required this.ownerPhone,
    required this.listedDaysAgo,
    this.ownerId,
    this.status = PropertyStatus.active,
    this.code = '',
    this.address = '',
    this.latitude,
    this.longitude,
  });

  /// True when the seller dropped an exact pin on the map.
  bool get hasExactLocation => latitude != null && longitude != null;

  /// False once the seller marks it Sold or Rented: buyers can still see
  /// it, but can no longer send a request or an inquiry.
  bool get isAvailable => status == PropertyStatus.active;

  bool isOwnedBy(String? uid) => uid != null && ownerId == uid;

  /// A copy with a new availability (used when a seller marks it Sold).
  Property copyWith({PropertyStatus? status}) => Property(
    id: id,
    title: title,
    city: city,
    location: location,
    price: price,
    propertyType: propertyType,
    purpose: purpose,
    bedrooms: bedrooms,
    bathrooms: bathrooms,
    area: area,
    description: description,
    images: images,
    features: features,
    ownerName: ownerName,
    ownerPhone: ownerPhone,
    listedDaysAgo: listedDaysAgo,
    ownerId: ownerId,
    status: status ?? this.status,
    code: code,
    address: address,
    latitude: latitude,
    longitude: longitude,
  );

  /// Cover image shown on property cards ('' if a listing has no photos;
  /// image widgets then show a placeholder instead of crashing).
  String get image => images.isEmpty ? '' : images.first;

  /// Square feet in one Marla and one Kanal (Pakistani land units).
  /// 225 sq ft per Marla is the value used by most housing societies
  /// (e.g. DHA); 1 Kanal = 20 Marla.
  static const int sqFtPerMarla = 225;
  static const int sqFtPerKanal = 20 * sqFtPerMarla;

  /// [area] converted to square feet, so different units can be compared,
  /// filtered and sorted: "10 Marla" -> 2250, "1 Kanal" -> 4500,
  /// "2,100 sq ft" -> 2100. Returns 0 if the text cannot be read.
  int get areaSqFt {
    final match = RegExp(r'([\d.,]+)\s*([a-zA-Z. ]*)').firstMatch(area);
    if (match == null) return 0;
    final value = double.tryParse(match.group(1)!.replaceAll(',', '')) ?? 0;
    final unit = match.group(2)!.toLowerCase();
    if (unit.contains('kanal')) return (value * sqFtPerKanal).round();
    if (unit.contains('marla')) return (value * sqFtPerMarla).round();
    if (unit.contains('yd')) return (value * 9).round(); // square yards
    return value.round(); // sq ft
  }

  /// "DHA Phase 6, Lahore"
  String get fullLocation => '$location, $city';

  bool get isForRent => purpose == PropertyPurpose.rent;

  /// "Added today" / "Added 1 day ago" / "Added 5 days ago"
  String get listedLabel {
    if (listedDaysAgo == 0) return 'Added today';
    if (listedDaysAgo == 1) return 'Added 1 day ago';
    return 'Added $listedDaysAgo days ago';
  }

  /// Initials for the owner avatar: "Ahmed Raza" -> "AR".
  String get ownerInitials => ownerName
      .split(' ')
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  /// Badge text on cards: "For sale" / "For rent".
  String get purposeLabel => isForRent ? 'For rent' : 'For sale';

  /// Small heading on details: "HOUSE FOR SALE".
  String get typeAndPurposeLabel =>
      '${propertyType.label} ${isForRent ? 'for rent' : 'for sale'}'
          .toUpperCase();

  /// Price formatted the Pakistani way:
  /// 45000000 -> "PKR 4.50 Crore", 8500000 -> "PKR 85.00 Lakh",
  /// rentals get "/month", e.g. "PKR 1.50 Lakh/month".
  String get formattedPrice {
    final amount = PriceFormatter.pkr(price);
    return isForRent ? '$amount/month' : amount;
  }

  /// Converts the listing to a Map for Firestore (see FirestoreDatabase).
  /// [listedAt] replaces [listedDaysAgo], so "Added 2 days ago" stays correct
  /// as time passes.
  Map<String, Object?> toMap({required DateTime listedAt}) => {
    'title': title,
    'city': city,
    'location': location,
    'price': price,
    'propertyType': propertyType.name, // "house" / "apartment" / "plot"
    'purpose': purpose.name, // "buy" / "rent"
    'bedrooms': bedrooms,
    'bathrooms': bathrooms,
    'area': area,
    'description': description,
    'images': images,
    'features': features,
    'ownerName': ownerName,
    'ownerPhone': ownerPhone,
    'listedAt': listedAt,
  };

  /// Builds a listing from a Firestore document.
  /// Missing fields get safe defaults instead of crashing the app.
  factory Property.fromMap(
    String id,
    Map<String, dynamic> map, {
    DateTime? now,
  }) {
    final listedAt = map['listedAt'] as DateTime?;
    final today = now ?? DateTime.now();
    final daysAgo = listedAt == null
        ? 0
        : today.difference(listedAt).inDays.clamp(0, 9999);
    return Property(
      id: id,
      title: map['title'] as String? ?? 'Untitled property',
      city: map['city'] as String? ?? '',
      location: map['location'] as String? ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      propertyType: PropertyType.values.firstWhere(
        (t) => t.name == map['propertyType'],
        orElse: () => PropertyType.house,
      ),
      purpose: PropertyPurpose.values.firstWhere(
        (p) => p.name == map['purpose'],
        orElse: () => PropertyPurpose.buy,
      ),
      bedrooms: (map['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (map['bathrooms'] as num?)?.toInt() ?? 0,
      area: map['area'] as String? ?? '',
      description: map['description'] as String? ?? '',
      images: List<String>.from(map['images'] as List? ?? const []),
      features: List<String>.from(map['features'] as List? ?? const []),
      ownerName: map['ownerName'] as String? ?? 'PropMap',
      ownerPhone: map['ownerPhone'] as String? ?? '',
      listedDaysAgo: daysAgo,
      ownerId: map['ownerId'] as String?,
      status: PropertyStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => PropertyStatus.active,
      ),
      code: map['code'] as String? ?? '',
      address: map['address'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}
