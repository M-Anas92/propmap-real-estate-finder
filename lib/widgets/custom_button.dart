import 'package:flutter/material.dart';

import 'animations.dart';
import '../theme/app_palette.dart';

/// The big green button used for main actions
/// ("Sign In", "Create Account", "Apply Filters", "Contact Owner"...).
///
/// Shows a spinner instead of the label while [isLoading] is true, and is
/// disabled while loading so it can't be tapped twice.
class CustomButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon; // shown before the label
  final IconData? trailingIcon; // shown after the label, e.g. an arrow
  final bool isLoading;

  const CustomButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    // PressableScale gives the button a gentle "press" when touched.
    return PressableScale(
      child: DecoratedBox(
        // Soft green shadow under the button, as in the Figma design.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: context.colors.primary.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          child: isLoading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: context.colors.onPrimary,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20),
                      const SizedBox(width: 10),
                    ],
                    // Flexible + ellipsis so long labels never overflow.
                    Flexible(
                      child: Text(label, overflow: TextOverflow.ellipsis),
                    ),
                    if (trailingIcon != null) ...[
                      const SizedBox(width: 10),
                      Icon(trailingIcon, size: 20),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
