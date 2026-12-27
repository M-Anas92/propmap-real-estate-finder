import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// One tab of the bottom navigation bar.
class AppNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AppNavItem(this.icon, this.activeIcon, this.label);
}

/// Rounded, floating bottom navigation bar. By default it has the buyer's
/// 5 tabs (Home, Search, Messages, Favorites, Profile); the Seller panel
/// passes its own 6 [items]. [badges] puts a small count on a tab, e.g.
/// `{2: 3}` shows "3" on the third tab (unread chats).
///
/// The icons, labels and light-green pill behind the active icon follow the
/// Figma design; the bar itself is a rounded card (as required in the brief)
/// instead of the flat full-width bar in Figma.
class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.items = buyerItems,
    this.badges = const {},
  });

  final List<AppNavItem> items;
  final Map<int, int> badges;

  static const List<AppNavItem> buyerItems = [
    AppNavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    AppNavItem(Icons.search, Icons.search, 'Search'),
    AppNavItem(Icons.forum_outlined, Icons.forum, 'Messages'),
    AppNavItem(Icons.favorite_border, Icons.favorite, 'Favorites'),
    AppNavItem(Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: context.colors.border),
          boxShadow: [
            BoxShadow(
              color: context.colors.textPrimary.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final selected = index == currentIndex;
            return Expanded(
              child: _NavButton(
                item: item,
                selected: selected,
                badge: badges[index] ?? 0,
                compact: items.length > 5,
                onTap: () => onTap(index),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  /// Six tabs: a narrower pill and slightly smaller labels so all fit.
  final bool compact;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
    this.badge = 0,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.primary
        : context.colors.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      label: badge > 0 ? '${item.label}, $badge unread' : item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // AnimatedContainer smoothly grows/fades the green pill.
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              width: selected ? (compact ? 48 : 56) : 40,
              height: 30,
              decoration: BoxDecoration(
                color: selected ? context.colors.tint : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Badge(
                isLabelVisible: badge > 0,
                label: Text(badge > 9 ? '9+' : '$badge'),
                backgroundColor: context.colors.error,
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  color: color,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
