import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shared look of the Splash and Onboarding screens, taken from the PDF
/// designs: a white page with a very soft green glow in the top-left
/// corner (and, on the splash, also in the bottom-right corner).
///
/// These two screens always use the light design – even when the user has
/// turned on dark mode – so they look exactly like the designs. It also
/// makes the status-bar icons dark so they stay visible on white.
class IntroBackground extends StatelessWidget {
  final Widget child;

  /// Adds the second glow in the bottom-right corner (splash only).
  final bool bottomGlow;

  const IntroBackground({
    super.key,
    required this.child,
    this.bottomGlow = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Theme(
        data: AppTheme.light,
        child: Material(
          color: AppColors.white,
          child: Stack(
            children: [
              const Positioned(left: -230, top: -230, child: _Glow()),
              if (bottomGlow)
                const Positioned(right: -230, bottom: -230, child: _Glow()),
              Positioned.fill(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// A large circle that fades from light green in the middle to white.
class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 460,
      height: 460,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [AppColors.introGlow, Color(0x00FFFFFF)],
        ),
      ),
    );
  }
}
