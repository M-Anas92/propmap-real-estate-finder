import 'package:flutter/material.dart';

import '../../data/app_images.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/animations.dart';
import '../../widgets/custom_button.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_palette.dart';
import '../../widgets/intro_background.dart';

/// Content of one onboarding page.
class _OnboardingPage {
  final String image;
  final String title;
  final String subtitle;

  const _OnboardingPage(this.image, this.title, this.subtitle);
}

const List<_OnboardingPage> _pages = [
  _OnboardingPage(
    AppImages.onboardingHome,
    'Find Your Dream Home',
    'Explore properties across Pakistan and discover homes that match your lifestyle.',
  ),
  _OnboardingPage(
    AppImages.onboardingLocation,
    'Search by Location',
    'Choose your preferred city and explore properties in the areas you love.',
  ),
  _OnboardingPage(
    AppImages.onboardingFavorites,
    'Save Your Favorite Properties',
    'Save interesting properties and easily revisit them whenever you want.',
  ),
];

/// Three swipeable intro pages with Skip / Back / Next / Get Started.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  bool get _isLastPage => _currentPage == _pages.length - 1;

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  /// Used by both Skip and Get Started: next is "How will you use
  /// PropMap?" (Buyer or Seller), then Login.
  void _finish() {
    Navigator.pushReplacementNamed(context, AppRoutes.role);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Layout from the onboarding PDFs. IntroBackground keeps these pages
    // light (white with a soft green corner) even in dark mode.
    return IntroBackground(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(28, 20, 28, 0),
              child: AppLogo(iconSize: 30, fontSize: 23),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemBuilder: (context, index) =>
                    _PageContent(page: _pages[index]),
              ),
            ),
            _PageIndicator(count: _pages.length, current: _currentPage),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
              // Builder: the buttons read the light theme set above.
              child: Builder(
                builder: (context) => _isLastPage
                    ? _lastPageButtons(context)
                    : _navigationRow(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Pages 1 and 2: [Back] [Skip] ........ [Next →]
  Widget _navigationRow(BuildContext context) {
    return Row(
      children: [
        if (_currentPage > 0)
          TextButton(
            onPressed: () => _goToPage(_currentPage - 1),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.textPrimary,
            ),
            child: const Text('Back'),
          ),
        TextButton(
          onPressed: _finish,
          style: TextButton.styleFrom(foregroundColor: AppColors.introText),
          child: const Text('Skip'),
        ),
        const Spacer(),
        SizedBox(
          width: 142,
          child: CustomButton(
            label: 'Next',
            trailingIcon: Icons.arrow_forward,
            onPressed: () => _goToPage(_currentPage + 1),
          ),
        ),
      ],
    );
  }

  /// Last page: full-width [Get Started →] with [Back] underneath.
  Widget _lastPageButtons(BuildContext context) {
    return Column(
      children: [
        CustomButton(
          label: 'Get Started',
          trailingIcon: Icons.arrow_forward,
          onPressed: _finish,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _goToPage(_currentPage - 1),
          style: TextButton.styleFrom(foregroundColor: AppColors.introText),
          child: const Text('Back'),
        ),
      ],
    );
  }
}

class _PageContent extends StatelessWidget {
  final _OnboardingPage page;

  const _PageContent({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Flexible lets the illustration shrink on small screens.
          Flexible(
            child: FadeSlideIn(
              offset: const Offset(0, 0),
              child: _ZoomIn(
                child: Image.asset(page.image, fit: BoxFit.contain),
              ),
            ),
          ),
          const SizedBox(height: 28),
          FadeSlideIn(
            index: 1,
            child: Text(
              page.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.17,
                letterSpacing: -0.6,
              ),
            ),
          ),
          const SizedBox(height: 14),
          FadeSlideIn(
            index: 2,
            child: Text(
              page.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.introText,
                height: 1.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grows the illustration from 90 % to full size when a page appears.
class _ZoomIn extends StatelessWidget {
  final Widget child;

  const _ZoomIn({required this.child});

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: AppMotion.slow,
      curve: AppMotion.standard,
      child: child,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
    );
  }
}

/// The three dots; the current page's dot is a wider green pill.
class _PageIndicator extends StatelessWidget {
  final int count;
  final int current;

  const _PageIndicator({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        final active = index == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : AppColors.introDot,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
