import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The colours a screen uses, in one object that changes with the theme.
///
/// Screens write `context.colors.textPrimary` instead of a fixed colour, so
/// the same screen looks right in Light Mode and Dark Mode. The two sets of
/// colours are defined once below ([AppPalette.light] and [AppPalette.dark]).
///
/// It is a [ThemeExtension], Flutter's official way to add custom colours
/// to [ThemeData], so it also animates smoothly when the theme changes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color primary; // brand green: buttons, links, selected items
  final Color onPrimary; // text and icons on top of [primary]
  final Color tint; // soft green background for chips and badges
  final Color background; // screen background
  final Color surface; // cards, sheets, inputs, navigation bar
  final Color textPrimary; // titles and main text
  final Color textSecondary; // subtitles, labels
  final Color textMuted; // hints, inactive icons
  final Color border; // card and input borders, dividers
  final Color toggleTrack; // Buy/Rent toggle background
  final Color error;
  final Color heroTint; // light green corner of the sign-in gradient

  const AppPalette({
    required this.primary,
    required this.onPrimary,
    required this.tint,
    required this.background,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.toggleTrack,
    required this.error,
    required this.heroTint,
  });

  /// Light Mode: the original Figma colours.
  static const AppPalette light = AppPalette(
    primary: AppColors.primary, // #166534
    onPrimary: AppColors.white,
    tint: AppColors.secondary, // #DCFCE7
    background: AppColors.background, // #F8FAFC
    surface: AppColors.white, // #FFFFFF
    textPrimary: AppColors.textPrimary, // #1E293B
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    border: AppColors.border,
    toggleTrack: AppColors.toggleTrack,
    error: AppColors.error,
    heroTint: Color(0xFFF0FDF4),
  );

  /// Dark Mode: same green identity on dark slate surfaces.
  static const AppPalette dark = AppPalette(
    primary: AppColors.primaryLight, // #22C55E reads well on dark
    onPrimary: Color(0xFF052E16), // very dark green text on bright green
    tint: Color(0xFF173B27),
    background: Color(0xFF101418),
    surface: Color(0xFF1E293B),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    textMuted: Color(0xFF64748B),
    border: Color(0xFF334155),
    toggleTrack: Color(0xFF16261C),
    error: Color(0xFFF87171),
    heroTint: Color(0xFF13281C),
  );

  @override
  AppPalette copyWith({
    Color? primary,
    Color? onPrimary,
    Color? tint,
    Color? background,
    Color? surface,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? toggleTrack,
    Color? error,
    Color? heroTint,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      tint: tint ?? this.tint,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      toggleTrack: toggleTrack ?? this.toggleTrack,
      error: error ?? this.error,
      heroTint: heroTint ?? this.heroTint,
    );
  }

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      tint: mix(tint, other.tint),
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      border: mix(border, other.border),
      toggleTrack: mix(toggleTrack, other.toggleTrack),
      error: mix(error, other.error),
      heroTint: mix(heroTint, other.heroTint),
    );
  }
}

/// Short way to reach the palette: `context.colors.primary`.
extension AppPaletteContext on BuildContext {
  AppPalette get colors =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
