import 'property_model.dart';

/// How the search results are ordered.
enum SortOption { newest, priceLow, priceHigh, largestArea }

extension SortOptionLabel on SortOption {
  String get label {
    switch (this) {
      case SortOption.newest:
        return 'Newest listings';
      case SortOption.priceLow:
        return 'Lowest price';
      case SortOption.priceHigh:
        return 'Highest price';
      case SortOption.largestArea:
        return 'Largest area';
    }
  }
}

/// The user's search criteria (Home search bar and Search screen).
///
/// All filtering and sorting lives here, not in a widget, so it is written
/// once, reused by every screen and easy to unit-test. Every filter that is
/// set must match (they are combined with AND).
class SearchFilters {
  final String query; // free text: city, area or title, e.g. "DHA Lahore"
  final String? city; // null = all cities
  final PropertyPurpose purpose; // Buy or Rent
  final PropertyType? type; // null = all types
  final int? minPrice; // PKR, null = no minimum
  final int? maxPrice; // PKR, null = no maximum
  final int? minBedrooms; // e.g. 3 means "3+", null = any
  final int? minBathrooms; // e.g. 2 means "2+", null = any
  final int? minAreaSqFt; // null = no minimum
  final int? maxAreaSqFt; // null = no maximum
  final SortOption sort;

  const SearchFilters({
    this.query = '',
    this.city,
    this.purpose = PropertyPurpose.buy,
    this.type,
    this.minPrice,
    this.maxPrice,
    this.minBedrooms,
    this.minBathrooms,
    this.minAreaSqFt,
    this.maxAreaSqFt,
    this.sort = SortOption.newest,
  });

  /// True if [property] satisfies every filter that is set.
  bool matches(Property property) {
    if (property.purpose != purpose) return false;
    if (type != null && property.propertyType != type) return false;
    if (city != null && property.city != city) return false;
    if (minPrice != null && property.price < minPrice!) return false;
    if (maxPrice != null && property.price > maxPrice!) return false;
    if (minBedrooms != null && property.bedrooms < minBedrooms!) return false;
    if (minBathrooms != null && property.bathrooms < minBathrooms!) {
      return false;
    }
    final area = property.areaSqFt;
    if (minAreaSqFt != null && area < minAreaSqFt!) return false;
    if (maxAreaSqFt != null && area > maxAreaSqFt!) return false;

    // Every typed word must appear somewhere in title, area or city,
    // so "dha lahore" finds "DHA Phase 6, Lahore".
    final words = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);
    final searchable = '${property.title} ${property.location} ${property.city}'
        .toLowerCase();
    return words.every(searchable.contains);
  }

  /// The matching properties, keeping the order they were given in
  /// (used by Home's Featured row, which shows listings as published).
  List<Property> filter(List<Property> properties) =>
      properties.where(matches).toList();

  /// The matching properties, in the chosen [sort] order (Search results).
  List<Property> apply(List<Property> properties) {
    final results = filter(properties);
    int compare(Property a, Property b) {
      switch (sort) {
        case SortOption.newest:
          return a.listedDaysAgo.compareTo(b.listedDaysAgo);
        case SortOption.priceLow:
          return a.price.compareTo(b.price);
        case SortOption.priceHigh:
          return b.price.compareTo(a.price);
        case SortOption.largestArea:
          return b.areaSqFt.compareTo(a.areaSqFt);
      }
    }

    // A stable sort keeps equal items in their original (newest) order.
    _stableSort(results, compare);
    return results;
  }

  /// Short labels of the filters that are switched on, for the
  /// "selected filters" chips above the results. Buy/Rent and sorting are
  /// always set, so they are not counted.
  List<String> get activeLabels => [
    if (query.trim().isNotEmpty) '"${query.trim()}"',
    if (city != null) city!,
    if (type != null) type!.pluralLabel,
    if (minPrice != null || maxPrice != null) 'Price',
    if (minBedrooms != null) '$minBedrooms+ beds',
    if (minBathrooms != null) '$minBathrooms+ baths',
    if (minAreaSqFt != null || maxAreaSqFt != null) 'Area',
  ];

  int get activeCount => activeLabels.length;

  SearchFilters copyWith({SortOption? sort}) => SearchFilters(
    query: query,
    city: city,
    purpose: purpose,
    type: type,
    minPrice: minPrice,
    maxPrice: maxPrice,
    minBedrooms: minBedrooms,
    minBathrooms: minBathrooms,
    minAreaSqFt: minAreaSqFt,
    maxAreaSqFt: maxAreaSqFt,
    sort: sort ?? this.sort,
  );
}

/// Simple insertion sort that never reorders equal items (Dart's own
/// List.sort does not promise that). Lists here are small, so it is fast.
void _stableSort<T>(List<T> list, int Function(T, T) compare) {
  if (list.length < 2) return;
  final sorted = <T>[];
  for (final item in list) {
    var i = sorted.length;
    while (i > 0 && compare(sorted[i - 1], item) > 0) {
      i--;
    }
    sorted.insert(i, item);
  }
  list
    ..clear()
    ..addAll(sorted);
}
