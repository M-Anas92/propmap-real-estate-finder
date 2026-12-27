import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'test_helpers.dart';

/// Builds the real app with nobody signed in (fake Firebase).
Future<TestApp> pumpApp(
  WidgetTester tester, {
  Map<String, Object> saved = const {},
}) => pumpPropMap(tester, saved: saved);

/// Waits for the splash, then taps Skip on the onboarding (shown on every
/// launch while signed out) to reach the Login screen.
Future<void> skipOnboarding(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 2300));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Skip'));
  await tester.pumpAndSettle();
  // "How will you use PropMap?" comes before Login.
  expect(find.text('How will you use PropMap?'), findsOneWidget);
  await tester.tap(find.text('Continue as Buyer'));
  await tester.pumpAndSettle();
  expect(find.text('Welcome Back!'), findsOneWidget);
}

void main() {
  // Tests run offline, so don't try to download the Inter font.
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('first launch: splash -> onboarding -> skip -> login', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Find Your Perfect Home'), findsOneWidget); // splash

    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(find.text('Find Your Dream Home'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Search by Location'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.text('How will you use PropMap?'), findsOneWidget);
    expect(find.text('Continue as Buyer'), findsOneWidget);

    await tester.tap(find.text('Continue as Buyer'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back!'), findsOneWidget);

    // Android Back returns to the role screen, so the role can be changed.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('How will you use PropMap?'), findsOneWidget);
  });

  testWidgets('login shows validation errors for empty fields', (tester) async {
    await pumpApp(tester);
    await skipOnboarding(tester);

    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('existing account signs in and reaches the main screen', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    app.auth.accounts['sara@mail.com'] = 'secret123';
    await skipOnboarding(tester);

    // No demo account hint any more.
    expect(find.textContaining('Demo login'), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(0), 'sara@mail.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Featured Properties'), findsOneWidget); // Home tab
    expect(find.text('Modern Family Villa').hitTestable(), findsOneWidget);
  });

  testWidgets('wrong password shows the error and stays on Login', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    app.auth.accounts['sara@mail.com'] = 'secret123';
    await skipOnboarding(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'sara@mail.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-pass');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
  });

  testWidgets('Google button explains when the provider is not turned on', (
    tester,
  ) async {
    await pumpApp(tester);
    await skipOnboarding(tester);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not turned on'), findsOneWidget);
  });

  testWidgets('sign up creates the account and saves the profile', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await skipOnboarding(tester);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sara Ahmed');
    await tester.enterText(fields.at(1), 'sara@mail.com');
    await tester.enterText(fields.at(2), '03001234567');
    await tester.enterText(fields.at(3), 'propmap123');
    await tester.enterText(fields.at(4), 'propmap123');
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, Sara 👋'), findsOneWidget);
    expect(app.auth.accounts['sara@mail.com'], 'propmap123');
    expect(app.db.users['uid-sara@mail.com']!.profile.phone, '03001234567');
  });

  testWidgets('forgot password sends the reset e-mail', (tester) async {
    final app = await pumpApp(tester);
    await skipOnboarding(tester);

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'sara@mail.com');
    await tester.tap(find.text('Send Reset Link'));
    await tester.pumpAndSettle();

    expect(app.auth.resetEmailsSent, ['sara@mail.com']);
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.textContaining('Demo'), findsNothing);
  });

  testWidgets('sign up requires terms and matching passwords', (tester) async {
    await pumpApp(tester);
    await skipOnboarding(tester);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Create Your Account'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ali Khan');
    await tester.enterText(fields.at(1), 'ali@example.com');
    await tester.enterText(fields.at(2), '03001234567');
    await tester.enterText(fields.at(3), 'propmap123');
    await tester.enterText(fields.at(4), 'propmap999');

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(
      find.text('Please accept the Terms & Conditions to continue'),
      findsOneWidget,
    );
  });
}
