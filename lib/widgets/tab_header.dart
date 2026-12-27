import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// White title bar at the top of the Search, Favorites and Profile tabs
/// ("Search Properties", "My Profile"...), with an optional action icon.
class TabHeader extends StatelessWidget {
  final String title;
  final Widget? action;

  const TabHeader({super.key, required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.surface,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: context.colors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                if (action != null) action!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
