import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// The 44×44 rounded-square button from Figma
/// (back arrow, notification bell, favorite heart on Details).
class SquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;
  final Color? iconColor; // default: the theme's main text colour

  const SquareIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: context.colors.border),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              color: iconColor ?? context.colors.textPrimary,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
