import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import 'backend/app_database.dart';
import 'backend/auth_backend.dart';

/// The signed-in user's profile (name, email, phone) and settings, stored in
/// Firestore at users/{uid}.
///
/// It notifies listeners, so the Profile screen and the Home greeting update
/// as soon as the profile loads or is edited.
class ProfileService extends ChangeNotifier {
  final AppDatabase _db;

  ProfileService(this._db);

  String? _uid;
  UserProfile _profile = UserProfile.empty;
  bool _notificationsEnabled = true;

  // Counts saves, so a slow load that started earlier cannot overwrite a
  // newer save (e.g. Sign Up saving the phone number).
  int _version = 0;

  UserProfile get profile => _profile;

  /// Settings switch on the Profile screen, saved to the user's account.
  bool get notificationsEnabled => _notificationsEnabled;

  /// Loads the profile of [user], or clears it when [user] is null.
  /// Called automatically on sign-in and sign-out (see session.dart).
  Future<void> loadFor(AppUser? user) async {
    _uid = user?.uid;
    final startVersion = ++_version;
    if (user == null) {
      _profile = UserProfile.empty;
      _notificationsEnabled = true;
      notifyListeners();
      return;
    }

    // Show what Firebase Auth already knows while the document loads.
    _profile = UserProfile(
      fullName: user.displayName ?? '',
      email: user.email,
      phone: '',
    );
    notifyListeners();

    try {
      final record = await _db.loadUser(user.uid);
      if (startVersion != _version || record == null) return;
      // The email always comes from the sign-in account.
      _profile = record.profile.copyWith(email: user.email);
      _notificationsEnabled = record.notificationsEnabled;
      notifyListeners();
    } catch (e) {
      debugPrint('Could not load profile: $e');
    }
  }

  /// Saves a new profile (from Sign Up or Edit Profile).
  Future<void> update(UserProfile newProfile) async {
    _version++;
    _profile = newProfile;
    notifyListeners();
    await _save();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _version++;
    _notificationsEnabled = value;
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final uid = _uid;
    if (uid == null) return;
    await _db.saveUser(
      uid,
      UserRecord(
        profile: _profile,
        notificationsEnabled: _notificationsEnabled,
      ),
    );
  }
}
