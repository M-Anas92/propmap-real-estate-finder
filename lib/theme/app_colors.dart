import 'package:flutter/material.dart';

/// All colours used in PropMap, taken from the Figma design system.
///
/// Keeping colours in one place means every screen stays consistent,
/// and changing a colour later only needs one edit.
class AppColors {
  // Private constructor: this class only holds constants and is never created.
  AppColors._();

  // Brand colours (from the project brief / Figma)
  static const Color primary = Color(0xFF166534); // Primary Green
  static const Color secondary = Color(0xFFDCFCE7); // Secondary (light) Green
  static const Color background = Color(0xFFF8FAFC);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color white = Color(0xFFFFFFFF);

  // Supporting colours used by the Figma screens
  static const Color primaryLight = Color(0xFF22C55E); // logo gradient end
  static const Color textSecondary = Color(0xFF64748B); // subtitles, hints
  static const Color textMuted = Color(
    0xFF94A3B8,
  ); // placeholders, inactive icons
  static const Color border = Color(0xFFE2E8F0); // card and input borders
  static const Color toggleTrack = Color(
    0xFFE8F0EA,
  ); // Buy/Rent toggle background
  static const Color error = Color(0xFFDC2626);

  // Splash and Onboarding (from the PDF designs; these screens are always light)
  static const Color introGlow = Color(0xFFECF8EF); // soft corner glow
  static const Color introText = Color(0xFF738079); // tagline and body text
  static const Color introDot = Color(0xFFDBE8DF); // inactive page dot
  static const Color introSpinnerTrack = Color(0xFFE5F3E9);
}
