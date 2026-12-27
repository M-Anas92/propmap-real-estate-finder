import 'package:flutter/foundation.dart';

import '../models/property_model.dart';
import 'backend/app_database.dart';
import 'property_service.dart';

/// Keeps track of which properties the user saved as favorites.
///
/// It is a [ChangeNotifier]: when favorites change it calls
/// [notifyListeners], and every widget watching it (heart icons, the
/// Favorites screen) rebuilds automatically.
///
/// Favorites are saved to the user's account in Firestore
/// (users/{uid}/favorites), so they appear on any device they sign in on.
class FavoritesService extends ChangeNotifier {
  final AppDatabase _db;
  final PropertyService _properties;

  FavoritesService(this._db, this._properties) {
    // Re-read [favorites] when the listings finish loading.
    _properties.addListener(notifyListeners);
  }

  String? _uid;
  final Set<String> _favoriteIds = {};

  /// Loads the favorites of user [uid], or clears them when [uid] is null.
  /// Called automatically on sign-in and sign-out (see session.dart).
  Future<void> loadFor(String? uid) async {
    _uid = uid;
    _favoriteIds.clear();
    notifyListeners();
    if (uid == null) return;
    try {
      final ids = await _db.loadFavoriteIds(uid);
      if (_uid != uid) return; // someone else signed in meanwhile
      _favoriteIds.addAll(ids);
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load favorites: $e');
    }
  }

  bool isFavorite(String propertyId) => _favoriteIds.contains(propertyId);

  /// Favorite properties, in the same order as the listings.
  List<Property> get favorites =>
      _properties.properties.where((p) => _favoriteIds.contains(p.id)).toList();

  int get count => favorites.length;

  /// Adds the property if it is not saved, removes it if it is.
  /// Returns true if the property is now a favorite.
  Future<bool> toggle(String propertyId) async {
    final added = !_favoriteIds.contains(propertyId);
    if (added) {
      await _add(propertyId);
    } else {
      await remove(propertyId);
    }
    return added;
  }

  Future<void> remove(String propertyId) async {
    if (!_favoriteIds.remove(propertyId)) return;
    notifyListeners(); // update the UI immediately, then save
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.removeFavorite(uid, propertyId);
    } catch (e) {
      debugPrint('Could not remove favorite: $e');
      _favoriteIds.add(propertyId); // undo, so the screen stays truthful
      notifyListeners();
    }
  }

  Future<void> _add(String propertyId) async {
    _favoriteIds.add(propertyId);
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.addFavorite(uid, propertyId);
    } catch (e) {
      debugPrint('Could not save favorite: $e');
      _favoriteIds.remove(propertyId);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _properties.removeListener(notifyListeners);
    super.dispose();
  }
}
