import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_palette.dart';

/// Shared sizes so spacing and corner radius match across screens.
class AppSizes {
  AppSizes._();

  static const double screenPadding = 24; // left/right padding in Figma
  static const double fieldHeight = 56; // inputs and main buttons
  static const double radiusSmall = 12;
  static const double radiusMedium = 16; // inputs, buttons
  static const double radiusLarge = 20; // property cards
  static const double radiusPill = 100; // chips, nav indicator

  /// Space to leave at the bottom of scrolling tab content so the floating
  /// bottom navigation bar never covers the last item.
  static const double navBarClearance = 110;
}

/// The Material themes for the whole app (Light Mode and Dark Mode).
///
/// Flutter widgets (buttons, text fields, app bars...) read their default
/// look from this theme, so most screens need very little styling code.
/// Both themes are built by the same function from an [AppPalette], so
/// they always have the same shapes and fonts, only different colours.
class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(AppPalette.light, Brightness.light);

  static ThemeData get dark => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = isDark
        ? ThemeData(brightness: Brightness.dark).textTheme
        : ThemeData(brightness: Brightness.light).textTheme;

    // Inter is the font used in the Figma design.
    final textTheme = GoogleFonts.interTextTheme(
      base,
    ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    final roundedField = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      borderSide: BorderSide(color: c.border),
    );

    final sheetShape = const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      pageTransitionsTheme: appPageTransitions,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      extensions: [c],
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
        primary: c.primary,
        onPrimary: c.onPrimary,
        secondary: c.tint,
        onSecondary: c.primary,
        surface: c.surface,
        onSurface: c.textPrimary,
        onSurfaceVariant: c.textSecondary,
        outline: c.border,
        outlineVariant: c.border,
        error: c.error,
      ),
      dividerColor: c.border,
      dividerTheme: DividerThemeData(color: c.border, space: 1),
      iconTheme: IconThemeData(color: c.textSecondary),
      textTheme: textTheme.copyWith(
        // Big screen titles, e.g. "Welcome Back!"
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w700,
        ),
        // Section titles, e.g. "Featured Properties"
        titleLarge: textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          fontSize: 14,
          color: c.textSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        // Status-bar icons: dark on light screens, light on dark screens.
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        hintStyle: GoogleFonts.inter(fontSize: 15, color: c.textMuted),
        prefixIconColor: c.textSecondary,
        suffixIconColor: c.textSecondary,
        border: roundedField,
        enabledBorder: roundedField,
        disabledBorder: roundedField,
        focusedBorder: roundedField.copyWith(
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: roundedField.copyWith(
          borderSide: BorderSide(color: c.error),
        ),
        focusedErrorBorder: roundedField.copyWith(
          borderSide: BorderSide(color: c.error, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.primary.withValues(alpha: 0.4),
          disabledForegroundColor: c.onPrimary,
          minimumSize: const Size.fromHeight(AppSizes.fieldHeight),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: c.surface,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: c.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.onPrimary : c.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.primary : c.border,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.tint,
        side: BorderSide(color: c.border),
        labelStyle: GoogleFonts.inter(fontSize: 13, color: c.textPrimary),
        checkmarkColor: c.primary,
        shape: const StadiumBorder(),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.primary,
        textColor: c.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
          side: BorderSide(color: c.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: c.textPrimary,
        ),
        contentTextStyle: GoogleFonts.inter(
          fontSize: 14,
          color: c.textSecondary,
          height: 1.5,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        dragHandleColor: c.border,
        shape: sheetShape,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: GoogleFonts.inter(fontSize: 14, color: c.textPrimary),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        // Dark pill in Light Mode, light pill in Dark Mode: always stands out.
        backgroundColor: isDark ? const Color(0xFFF1F5F9) : c.textPrimary,
        contentTextStyle: GoogleFonts.inter(
          fontSize: 14,
          color: isDark ? AppColors.textPrimary : AppColors.white,
        ),
        actionTextColor: isDark ? AppColors.primary : AppColors.secondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
      ),
    );
  }
}
