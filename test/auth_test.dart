import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/data/sample_properties.dart';
import 'package:propmap/models/user_model.dart';
import 'package:propmap/services/auth_service.dart';
import 'package:propmap/services/backend/auth_backend.dart';
import 'package:propmap/services/backend/firebase_auth_backend.dart';
import 'package:propmap/services/favorites_service.dart';
import 'package:propmap/services/profile_service.dart';
import 'package:propmap/services/property_service.dart';
import 'package:propmap/services/session.dart';
import 'package:propmap/utils/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('ali@'), isNotNull);
      expect(Validators.email('ali@uettaxila.edu.pk'), isNull);
    });

    test('Pakistani phone numbers', () {
      expect(Validators.phone('03001234567'), isNull);
      expect(Validators.phone('+92 300 1234567'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone(''), isNotNull);
    });

    test('new password needs 8+ chars with letters and numbers', () {
      expect(Validators.newPassword('abc12'), isNotNull);
      expect(Validators.newPassword('abcdefgh'), isNotNull);
      expect(Validators.newPassword('propmap123'), isNull);
    });

    test('confirm password must match', () {
      final validator = Validators.confirmPassword(() => 'propmap123');
      expect(validator('propmap124'), 'Passwords do not match');
      expect(validator('propmap123'), isNull);
    });

    test('full name', () {
      expect(Validators.fullName('Al'), isNotNull);
      expect(Validators.fullName('Ali Khan'), isNull);
      expect(Validators.fullName('Ali123'), isNotNull);
    });
  });

  group('AuthService (with fake Firebase)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('sign up, logout, then sign in with the new account', () async {
      final auth = AuthService(FakeAuthBackend());
      await auth.load();
      expect(auth.isLoggedIn, isFalse);

      expect(
        await auth.signUp(
          fullName: 'Sara Ahmed',
          email: 'Sara@Mail.com',
          password: 'secret123',
        ),
        isNull,
      );
      expect(auth.isLoggedIn, isTrue);
      expect(auth.user!.displayName, 'Sara Ahmed');

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);

      // Email is case-insensitive.
      expect(
        await auth.signIn(email: 'sara@mail.com', password: 'secret123'),
        isNull,
      );
      expect(auth.isLoggedIn, isTrue);
    });

    test('errors from the backend are returned as messages', () async {
      final backend = FakeAuthBackend();
      final auth = AuthService(backend);
      await auth.load();
      await auth.signUp(
        fullName: 'Sara Ahmed',
        email: 'sara@mail.com',
        password: 'secret123',
      );
      await auth.logout();

      expect(
        await auth.signIn(email: 'sara@mail.com', password: 'nope'),
        'Incorrect email or password.',
      );
      expect(
        await auth.signUp(
          fullName: 'Sara',
          email: 'sara@mail.com',
          password: 'x1234567',
        ),
        contains('already exists'),
      );
      expect(
        await auth.signInWithProvider(SocialProvider.google),
        contains('not turned on'),
      );
      expect(auth.isLoggedIn, isFalse);
    });

    test('a signed-in account is restored when the app starts', () async {
      final auth = AuthService(FakeAuthBackend(signedIn: testUser));
      await auth.load();
      expect(auth.isLoggedIn, isTrue);
      expect(auth.user!.email, testUser.email);
    });

    test('password reset is sent through the backend', () async {
      final backend = FakeAuthBackend();
      final auth = AuthService(backend);
      expect(await auth.sendPasswordReset(' ali@mail.com '), isNull);
      expect(backend.resetEmailsSent, ['ali@mail.com']);
    });
  });

  test('Firebase error codes become friendly messages', () {
    expect(
      FirebaseAuthBackend.messageFor('invalid-credential'),
      'Incorrect email or password.',
    );
    expect(
      FirebaseAuthBackend.messageFor('email-already-in-use'),
      contains('already exists'),
    );
    expect(
      FirebaseAuthBackend.messageFor('network-request-failed'),
      contains('internet'),
    );
    expect(
      FirebaseAuthBackend.messageFor('something-new'),
      contains('something-new'),
    );
  });

  group('Session: data follows the signed-in user', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<(AuthService, ProfileService, FavoritesService, PropertyService)>
    build(FakeAuthBackend backend, FakeDatabase db) async {
      final auth = AuthService(backend);
      final properties = PropertyService(db);
      final favorites = FavoritesService(db, properties);
      final profile = ProfileService(db);
      await auth.load();
      connectServices(
        auth: auth,
        profile: profile,
        favorites: favorites,
        properties: properties,
      );
      await pumpEventQueue();
      return (auth, profile, favorites, properties);
    }

    test('sign-up profile with phone is saved to the database', () async {
      final db = FakeDatabase();
      final (auth, profile, _, properties) = await build(FakeAuthBackend(), db);
      expect(properties.status, LoadStatus.idle); // nobody signed in yet

      await auth.signUp(
        fullName: 'Sara Ahmed',
        email: 'sara@mail.com',
        password: 'secret123',
      );
      await profile.update(
        const UserProfile(
          fullName: 'Sara Ahmed',
          email: 'sara@mail.com',
          phone: '03001234567',
        ),
      );
      await pumpEventQueue();

      expect(db.users['uid-sara@mail.com']!.profile.phone, '03001234567');
      expect(
        profile.profile.phone,
        '03001234567',
      ); // not overwritten by the load
      expect(properties.status, LoadStatus.ready);
      expect(properties.properties, hasLength(sampleProperties.length));
    });

    test('favorites are saved per user and cleared on logout', () async {
      final db = FakeDatabase();
      final (auth, _, favorites, _) = await build(
        FakeAuthBackend(signedIn: testUser),
        db,
      );

      await favorites.toggle('p3');
      expect(db.favorites[testUser.uid], {'p3'});
      expect(favorites.favorites.single.id, 'p3');

      await auth.logout();
      await pumpEventQueue();
      expect(favorites.count, 0);
    });

    test('a failed save is undone so the heart stays truthful', () async {
      final db = FakeDatabase();
      final (_, _, favorites, _) = await build(
        FakeAuthBackend(signedIn: testUser),
        db,
      );
      db.offline = true;
      await favorites.toggle('p1');
      expect(favorites.isFavorite('p1'), isFalse);
    });

    test('listings report an error when offline', () async {
      final db = FakeDatabase()..offline = true;
      final (_, _, _, properties) = await build(
        FakeAuthBackend(signedIn: testUser),
        db,
      );
      expect(properties.status, LoadStatus.error);
    });
  });
}
