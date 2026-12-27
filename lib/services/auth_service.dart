import 'dart:async';

import 'package:flutter/foundation.dart';

import 'backend/auth_backend.dart';

/// Sign-in state for the whole app, backed by Firebase Authentication
/// (through [AuthBackend]).
///
/// Screens call [signIn], [signUp], [signInWithProvider],
/// [sendPasswordReset] and [logout]. Each returns null on success or a
/// message to show the user. Widgets watching this service rebuild when
/// someone signs in or out.
class AuthService extends ChangeNotifier {
  final AuthBackend _backend;
  StreamSubscription<AppUser?>? _subscription;

  AuthService(this._backend);

  AppUser? _user;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;

  /// Called once when the app starts: waits for Firebase to restore the
  /// account from the last session.
  Future<void> load() async {
    _user = await _backend.userChanges().first;
    _subscription = _backend.userChanges().listen((user) {
      _user = user;
      notifyListeners();
    });
    notifyListeners();
  }

  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _attempt(
      () =>
          _backend.signUp(email: email, password: password, fullName: fullName),
    );
  }

  Future<String?> signIn({required String email, required String password}) {
    return _attempt(() => _backend.signIn(email: email, password: password));
  }

  Future<String?> signInWithProvider(SocialProvider provider) {
    return _attempt(() => _backend.signInWithProvider(provider));
  }

  /// Firebase e-mails a secure link for choosing a new password.
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _backend.sendPasswordReset(email);
      return null;
    } on AuthFailure catch (e) {
      return e.message;
    }
  }

  Future<void> logout() async {
    await _backend.signOut();
    _user = null;
    notifyListeners();
  }

  /// Runs a sign-in action. On success the user is stored at once, so the
  /// next screen already sees them as signed in.
  Future<String?> _attempt(Future<AppUser> Function() action) async {
    try {
      _user = await action();
      notifyListeners();
      return null;
    } on AuthFailure catch (e) {
      return e.message;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
