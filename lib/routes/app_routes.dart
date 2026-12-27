import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/property_model.dart';
import '../screens/authentication/forgot_password_screen.dart';
import '../screens/authentication/login_screen.dart';
import '../screens/authentication/sign_up_screen.dart';
import '../screens/compare/compare_screen.dart';
import '../screens/main/main_shell.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/profile/my_inquiries_screen.dart';
import '../screens/profile/my_requests_screen.dart';
import '../screens/property_details/property_details_screen.dart';
import '../screens/recently_viewed/recently_viewed_screen.dart';
import '../screens/role/role_selection_screen.dart';
import '../screens/seller/seller_shell.dart';
import '../screens/splash/splash_screen.dart';
import '../services/recently_viewed_service.dart';
import '../services/role_service.dart';

/// All screen names in one place.
///
/// Screens navigate with `Navigator.pushNamed(context, AppRoutes.login)`
/// instead of typing strings, which avoids spelling mistakes.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signUp = '/sign-up';
  static const String forgotPassword = '/forgot-password';
  static const String main = '/main'; // Home + bottom navigation
  static const String role = '/role'; // "How will you use PropMap?"
  static const String seller = '/seller'; // Seller panel

  static Map<String, WidgetBuilder> get routes => {
    splash: (_) => const SplashScreen(),
    onboarding: (_) => const OnboardingScreen(),
    login: (_) => const LoginScreen(),
    signUp: (_) => const SignUpScreen(),
    forgotPassword: (_) => const ForgotPasswordScreen(),
    main: (_) => const MainShell(),
    role: (_) => const RoleSelectionScreen(),
    seller: (_) => const SellerShell(),
  };

  /// Where a signed-in user starts: the buyer app or the Seller panel,
  /// depending on the role picked on the role screen.
  static String homeFor(BuildContext context) =>
      context.read<RoleService>().isSeller ? seller : main;

  /// Opens the right panel after sign-in and removes the auth screens, so
  /// Back does not return to Login.
  static void openHome(BuildContext context) =>
      Navigator.pushNamedAndRemoveUntil(
        context,
        homeFor(context),
        (_) => false,
      );

  /// Opens Property Details on top of the main shell.
  /// The property object is passed directly to the screen's constructor.
  /// [heroTag] is the tapped card's photo tag, so the photo can fly
  /// smoothly from the card into the details gallery.
  ///
  /// It also records the visit in Recently Viewed, so every way of opening
  /// a property (cards, Compare, history, requests) is remembered.
  static Future<void> openPropertyDetails(
    BuildContext context,
    Property property, {
    String? heroTag,
  }) {
    final history = context.read<RecentlyViewedService>();
    final route = MaterialPageRoute<void>(
      builder: (_) =>
          PropertyDetailsScreen(property: property, heroTag: heroTag),
    );
    final closed = Navigator.push(context, route);

    // Record the visit once the page has finished opening, so the Home
    // history row does not reorder while the photo is flying.
    void record(AnimationStatus status) {
      if (status != AnimationStatus.completed) return;
      route.animation?.removeStatusListener(record);
      history.add(property.id);
    }

    final animation = route.animation;
    if (animation == null || animation.isCompleted) {
      history.add(property.id); // no opening animation to wait for
    } else {
      animation.addStatusListener(record);
    }
    return closed;
  }

  /// Secondary screens are opened on top of the tabs, so the bottom
  /// navigation keeps only its main tabs.
  static Future<void> openCompare(BuildContext context) =>
      _push(context, const CompareScreen());

  static Future<void> openRecentlyViewed(BuildContext context) =>
      _push(context, const RecentlyViewedScreen());

  static Future<void> openMyInquiries(BuildContext context) =>
      _push(context, const MyInquiriesScreen());

  static Future<void> openMyRequests(BuildContext context) =>
      _push(context, const MyRequestsScreen());

  static Future<void> _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}
