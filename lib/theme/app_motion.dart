import 'package:flutter/material.dart';

/// Animation timings used across PropMap, kept in one place so every
/// animation in the app feels like part of the same family.
class AppMotion {
  AppMotion._();

  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 480);
  static const Duration page = Duration(milliseconds: 420);

  /// Starts quickly and settles gently: the main "premium" curve.
  static const Curve standard = Curves.easeOutCubic;

  /// Overshoots slightly, used for playful pops (the favorite heart).
  static const Curve pop = Curves.easeOutBack;

  /// Delay between items in a list that animates in one after another.
  static const Duration stagger = Duration(milliseconds: 60);

  /// True when the phone's "Remove animations" accessibility option is on.
  /// Animations are skipped then, so the app respects that setting.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Page change used on Android, Web, Windows and Linux.
///
/// The new screen fades in while sliding a little from the right; the old
/// screen shrinks back slightly. iOS keeps its native slide, so the iPhone
/// "swipe from the edge to go back" gesture still works.
class PremiumPageTransitionsBuilder extends PageTransitionsBuilder {
  const PremiumPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Duration get reverseTransitionDuration => AppMotion.medium;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: AppMotion.standard,
      reverseCurve: Curves.easeInCubic,
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.standard,
      reverseCurve: Curves.easeInCubic,
    );

    return ScaleTransition(
      // Old page: shrinks to 95 % while a new page covers it.
      scale: Tween<double>(begin: 1, end: 0.95).animate(exit),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(enter),
          child: child,
        ),
      ),
    );
  }
}

/// The page transitions for every platform, used by the app theme.
const PageTransitionsTheme appPageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: PremiumPageTransitionsBuilder(),
    TargetPlatform.fuchsia: PremiumPageTransitionsBuilder(),
    TargetPlatform.windows: PremiumPageTransitionsBuilder(),
    TargetPlatform.linux: PremiumPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
);
