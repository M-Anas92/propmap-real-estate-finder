import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:propmap/widgets/property_map.dart';
import 'package:propmap/app.dart';
import 'package:propmap/services/auth_service.dart';
import 'package:propmap/services/backend/auth_backend.dart';
import 'package:propmap/services/favorites_service.dart';
import 'package:propmap/services/profile_service.dart';
import 'package:propmap/services/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Everything a widget test may want to inspect after pumping the app.
class TestApp {
  final FakeAuthBackend auth;
  final FakeDatabase db;
  final AppServices services;

  TestApp(this.auth, this.db, this.services);

  AuthService get authService => services.auth;
  FavoritesService get favorites => services.favorites;
  ProfileService get profile => services.profile;
}

/// Builds the real PropMap app on a phone-sized test screen, with the
/// in-memory fakes instead of Firebase (tests run offline).
///
/// [saved] pre-fills shared_preferences, e.g. `{'theme_mode': 'dark'}`.
/// [signedIn] starts the app with that account already signed in.
Future<TestApp> pumpPropMap(
  WidgetTester tester, {
  Map<String, Object> saved = const {},
  AppUser? signedIn,
  FakeDatabase? db,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false; // tests run offline
  MapTiles.enabled = false; // no map pictures without internet
  SharedPreferences.setMockInitialValues(saved);

  final authBackend = FakeAuthBackend(signedIn: signedIn);
  final database = db ?? FakeDatabase();
  if (signedIn != null) database.users[signedIn.uid] ??= testUserRecord;

  final services = AppServices(
    auth: AuthService(authBackend),
    database: database,
  );
  await services.start();

  tester.view.physicalSize = const Size(1080, 2800);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(PropMapApp(services: services));
  return TestApp(authBackend, database, services);
}

/// Starts the app signed in as [testUser] and waits past the splash screen.
Future<TestApp> pumpLoggedIn(WidgetTester tester, {FakeDatabase? db}) async {
  final app = await pumpPropMap(tester, signedIn: testUser, db: db);
  await tester.pump(const Duration(milliseconds: 2300));
  await tester.pumpAndSettle();
  return app;
}
