import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/property_model.dart';
import 'property_service.dart';

/// One entry in the viewing history.
class RecentView {
  final String propertyId;
  final DateTime viewedAt;

  const RecentView(this.propertyId, this.viewedAt);

  Map<String, dynamic> toJson() => {
    'id': propertyId,
    'at': viewedAt.toIso8601String(),
  };

  /// Returns null for a broken record instead of crashing.
  static RecentView? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final at = DateTime.tryParse('${json['at']}');
    if (id is! String || id.isEmpty || at == null) return null;
    return RecentView(id, at);
  }
}

/// Remembers the last [maxItems] properties the user opened.
///
/// * Opening a property moves it to the top (no duplicates).
/// * Only the newest 10 are kept.
/// * Saved on the phone with shared_preferences, one list per account, so
///   the history survives restarts and two users of one phone never mix.
class RecentlyViewedService extends ChangeNotifier {
  static const int maxItems = 10;

  final PropertyService _properties;

  RecentlyViewedService(this._properties) {
    _properties.addListener(notifyListeners);
  }

  String? _uid;
  List<RecentView> _views = [];

  /// Newest first.
  List<RecentView> get views => List.unmodifiable(_views);

  /// Viewed properties that still exist in the listings, newest first.
  List<Property> get properties => [
    for (final view in _views)
      if (_properties.byId(view.propertyId) case final property?) property,
  ];

  static String _keyFor(String uid) => 'recently_viewed_$uid';

  /// Loads the history of user [uid], or clears it on sign-out.
  Future<void> loadFor(String? uid) async {
    _uid = uid;
    _views = [];
    if (uid == null) {
      notifyListeners();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (_uid != uid) return; // another account signed in meanwhile
    try {
      final raw = jsonDecode(prefs.getString(_keyFor(uid)) ?? '[]');
      if (raw is List) {
        _views = raw
            .map(RecentView.tryParse)
            .whereType<RecentView>()
            .take(maxItems)
            .toList();
      }
    } on FormatException {
      _views = []; // damaged data: start a fresh history
    }
    notifyListeners();
  }

  /// Records that [propertyId] was opened just now.
  Future<void> add(String propertyId, {DateTime? at}) async {
    _views.removeWhere((view) => view.propertyId == propertyId);
    _views.insert(0, RecentView(propertyId, at ?? DateTime.now()));
    if (_views.length > maxItems) _views = _views.sublist(0, maxItems);
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    _views = [];
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final uid = _uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyFor(uid),
      jsonEncode(_views.map((view) => view.toJson()).toList()),
    );
  }

  @override
  void dispose() {
    _properties.removeListener(notifyListeners);
    super.dispose();
  }
}
