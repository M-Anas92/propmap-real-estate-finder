/// The few facts the app needs about a signed-in account.
class AppUser {
  final String uid; // Firebase's unique id for the account
  final String email;
  final String? displayName; // set at sign-up, or by Google

  const AppUser({required this.uid, required this.email, this.displayName});
}

/// Thrown when sign-in, sign-up or a password reset fails.
/// [message] is already written for the user, e.g. "Incorrect password."
class AuthFailure implements Exception {
  final String message;

  const AuthFailure(this.message);

  @override
  String toString() => message;
}

/// Social sign-in providers shown on the Login and Sign Up screens.
enum SocialProvider { google, facebook }

/// What the app needs from a sign-in system.
///
/// Why an interface? The real app uses [FirebaseAuthBackend], but the
/// automated tests use a small in-memory version, so they run offline and
/// never create real accounts. Screens only talk to AuthService, which only
/// talks to this interface.
abstract class AuthBackend {
  /// The account that is signed in right now, or null.
  AppUser? get currentUser;

  /// Emits the account every time someone signs in or out.
  /// The first value is the account restored from the last app session.
  Stream<AppUser?> userChanges();

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
  });

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signInWithProvider(SocialProvider provider);

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}
