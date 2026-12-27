import 'package:flutter/foundation.dart';

import '../models/property_model.dart';
import 'property_service.dart';

/// What happened when the user tapped "Compare" on a property.
enum CompareResult { added, removed, full }

/// The properties the user picked to compare side by side (up to 3).
///
/// Only property IDs are kept; the full property objects come from
/// [PropertyService], so the comparison always shows current listing data.
/// The list lives in memory for this session (it is a short-term choice,
/// like a shopping basket) and is cleared when the user signs out.
class CompareService extends ChangeNotifier {
  static const int maxItems = 3;

  final PropertyService _properties;
  final List<String> _ids = [];

  CompareService(this._properties) {
    _properties.addListener(notifyListeners);
  }

  List<String> get ids => List.unmodifiable(_ids);

  int get count => _ids.length;

  bool get isEmpty => _ids.isEmpty;

  bool get isFull => _ids.length >= maxItems;

  bool contains(String propertyId) => _ids.contains(propertyId);

  /// The selected properties, in the order they were added.
  /// IDs of listings that no longer exist are skipped safely.
  List<Property> get properties => [
    for (final id in _ids)
      if (_properties.byId(id) case final property?) property,
  ];

  /// Adds the property, or removes it if it is already selected.
  /// Returns [CompareResult.full] (and changes nothing) for a 4th property.
  CompareResult toggle(String propertyId) {
    if (_ids.remove(propertyId)) {
      notifyListeners();
      return CompareResult.removed;
    }
    if (isFull) return CompareResult.full;
    _ids.add(propertyId);
    notifyListeners();
    return CompareResult.added;
  }

  void remove(String propertyId) {
    if (_ids.remove(propertyId)) notifyListeners();
  }

  void clear() {
    if (_ids.isEmpty) return;
    _ids.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _properties.removeListener(notifyListeners);
    super.dispose();
  }
}
