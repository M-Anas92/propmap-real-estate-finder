import 'package:flutter/foundation.dart';

import '../models/property_model.dart';
import 'backend/app_database.dart';

enum LoadStatus { idle, loading, ready, error }

/// The property listings, downloaded from Firestore after sign-in.
///
/// Home, Search and Favorites all read [properties] from here, and show a
/// spinner or an error with "Try again" depending on [status].
class PropertyService extends ChangeNotifier {
  final AppDatabase _db;

  PropertyService(this._db);

  LoadStatus _status = LoadStatus.idle;
  List<Property> _properties = const [];

  LoadStatus get status => _status;
  List<Property> get properties => _properties;

  Property? byId(String id) {
    for (final property in _properties) {
      if (property.id == id) return property;
    }
    return null;
  }

  Future<void> load() async {
    _status = LoadStatus.loading;
    notifyListeners();
    try {
      _properties = await _db.fetchProperties();
      _status = LoadStatus.ready;
    } catch (e) {
      debugPrint('Could not load properties: $e');
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  /// Adds a newly published listing, or replaces an edited one, so Home,
  /// Search and the Seller panel show it without downloading everything.
  void upsert(Property property) {
    final list = [..._properties];
    final i = list.indexWhere((p) => p.id == property.id);
    if (i >= 0) {
      list[i] = property;
    } else {
      list.insert(0, property); // newest first
    }
    _properties = list;
    notifyListeners();
  }

  /// Removes a deleted listing.
  void remove(String id) {
    _properties = _properties.where((p) => p.id != id).toList();
    notifyListeners();
  }

  /// Forgets the listings (on logout).
  void clear() {
    _properties = const [];
    _status = LoadStatus.idle;
    notifyListeners();
  }
}
