import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'auth_backend.dart';

/// Real sign-in using Firebase Authentication.
///
/// Firebase stores the accounts and passwords securely on Google's servers
/// (passwords are never stored in the app), sends the password-reset e-mails,
/// and remembers the signed-in account between app launches.
class FirebaseAuthBackend implements AuthBackend {
  final FirebaseAuth _auth;

  FirebaseAuthBackend([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_toAppUser);

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
  }) {
    return _run(() async {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = result.user!;
      await user.updateDisplayName(fullName.trim());
      return AppUser(
        uid: user.uid,
        email: user.email ?? email.trim(),
        displayName: fullName.trim(),
      );
    });
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) {
    return _run(() async {
      final result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _toAppUser(result.user)!;
    });
  }

  @override
  Future<AppUser> signInWithProvider(SocialProvider provider) {
    return _run(() async {
      final AuthProvider authProvider = switch (provider) {
        SocialProvider.google => GoogleAuthProvider(),
        SocialProvider.facebook => FacebookAuthProvider(),
      };
      // Web opens a pop-up window; Android and iOS open a secure
      // browser page and return to the app when the user is done.
      final result = kIsWeb
          ? await _auth.signInWithPopup(authProvider)
          : await _auth.signInWithProvider(authProvider);
      return _toAppUser(result.user)!;
    });
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _run(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  @override
  Future<void> signOut() => _auth.signOut();

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }

  /// Runs a Firebase call and turns its error codes into friendly messages.
  static Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e.code));
    }
  }

  /// Friendly text for Firebase Auth error codes.
  static String messageFor(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'An account already exists with this email. Please sign in.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 8 letters and numbers.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'operation-not-allowed':
        return 'This sign-in method is not turned on for PropMap yet.';
      case 'account-exists-with-different-credential':
        return 'This email is already registered with another sign-in method.';
      case 'popup-blocked':
        return 'Your browser blocked the sign-in window. Allow pop-ups for this site and try again.';
      case 'unauthorized-domain':
        return 'This website address is not allowed to sign in to PropMap.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'web-context-canceled':
      case 'canceled':
      case 'user-cancelled':
        return 'Sign-in was cancelled.';
      default:
        return 'Something went wrong ($code). Please try again.';
    }
  }
}
