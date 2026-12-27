import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_logo.dart';
import '../../theme/app_colors.dart';
import '../../widgets/intro_background.dart';

/// First screen: logo, name and tagline with a short fade-in,
/// then moves to the right next screen:
/// * already logged in     -> Main app
/// * otherwise             -> Onboarding (every launch), then Login
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Drives the fade + slight zoom of the logo.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void initState() {
    super.initState();
    _goToNextScreen();
  }

  Future<void> _goToNextScreen() async {
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return; // the screen may have been closed meanwhile

    final auth = context.read<AuthService>();
    final next = auth.isLoggedIn
        ? AppRoutes.homeFor(context)
        : AppRoutes.onboarding;
    // pushReplacementNamed: the Back button should not return to the splash.
    Navigator.pushReplacementNamed(context, next);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    // Layout from "PropMap splash.pdf": white page, soft green corners,
    // logo + name + tagline in the middle, small spinner near the bottom.
    return IntroBackground(
      bottomGlow: true,
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Spacer(),
              FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween(begin: 0.85, end: 1.0).animate(animation),
                  child: const Column(
                    children: [
                      AppLogo(iconSize: 109, showName: false),
                      SizedBox(height: 26),
                      Text(
                        'PropMap',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                          letterSpacing: -0.8,
                        ),
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Find Your Perfect Home',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.introText,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                  backgroundColor: AppColors.introSpinnerTrack,
                ),
              ),
              const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}
