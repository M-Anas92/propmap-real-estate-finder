import 'package:flutter/material.dart';

import '../data/app_images.dart';
import '../theme/app_palette.dart';

/// PropMap logo: the green map-pin house icon, optionally followed by the name.
///
/// Used on the Splash screen (large), auth screens and the Home header (small).
class AppLogo extends StatelessWidget {
  final double iconSize;
  final bool showName;
  final double fontSize;

  const AppLogo({
    super.key,
    this.iconSize = 28,
    this.showName = true,
    this.fontSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    final icon = Image.asset(
      AppImages.logo,
      height: iconSize,
      // Exported from Figma at 4x, so it stays sharp at any size we use.
      filterQuality: FilterQuality.medium,
      semanticLabel: 'PropMap logo',
    );

    if (!showName) return icon;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        SizedBox(width: iconSize * 0.3),
        Text(
          'PropMap',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: context.colors.primary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
