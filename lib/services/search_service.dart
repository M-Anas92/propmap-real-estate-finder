import 'package:flutter/foundation.dart';

import '../models/search_filters.dart';

/// Holds the current search filters, shared by Home and Search.
///
/// When the user searches from Home, Home calls [apply] and switches to the
/// Search tab, which applies the same filters to PropertyService's listings.
class SearchService extends ChangeNotifier {
  SearchFilters _filters = const SearchFilters();

  SearchFilters get filters => _filters;

  void apply(SearchFilters filters) {
    _filters = filters;
    notifyListeners();
  }

  /// Back to defaults: no text, all cities, Buy, all types, any price.
  void clear() {
    _filters = const SearchFilters();
    notifyListeners();
  }
}
