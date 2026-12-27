import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../routes/app_routes.dart';
import '../../services/favorites_service.dart';
import '../../services/main_tab_controller.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/property_card.dart';
import '../../widgets/tab_header.dart';
import '../../theme/app_palette.dart';

/// "My Favorites" tab (Figma: Favorites + Favorites empty).
///
/// Remove a property by tapping its heart or swiping the card away;
/// a snackbar offers Undo. The list updates everywhere because it
/// watches [FavoritesService].
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesService>().favorites;

    return Column(
      children: [
        TabHeader(
          title: 'My Favorites',
          action: Icon(Icons.favorite_border, color: context.colors.primary),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Your saved properties',
                  style: TextStyle(
                    fontSize: 14,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              if (favorites.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.tint,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '${favorites.length} saved',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.colors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          // Fades between the empty message and the list.
          child: SmoothSwitcher(
            child: favorites.isEmpty
                ? const _EmptyFavorites()
                : ListView.separated(
                    key: const ValueKey('favorites-list'),
                    padding: const EdgeInsets.fromLTRB(
                      24,
                      16,
                      24,
                      AppSizes.navBarClearance,
                    ),
                    // +1 for the hint text at the end of the list.
                    itemCount: favorites.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      if (index == favorites.length) {
                        return Text(
                          'Tap the heart or swipe a card to remove it.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.textSecondary,
                          ),
                        );
                      }
                      return _SwipeToRemove(
                        property: favorites[index],
                        index: index,
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

/// Wraps a card so it can be swiped left/right to remove it, with Undo.
class _SwipeToRemove extends StatelessWidget {
  final Property property;
  final int index;

  const _SwipeToRemove({required this.property, required this.index});

  @override
  Widget build(BuildContext context) {
    final favorites = context.read<FavoritesService>();

    return Dismissible(
      key: ValueKey(property.id),
      background: const _RemoveBackground(alignment: Alignment.centerLeft),
      secondaryBackground: const _RemoveBackground(
        alignment: Alignment.centerRight,
      ),
      onDismissed: (_) {
        favorites.remove(property.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('${property.title} removed'),
              action: SnackBarAction(
                label: 'Undo',
                textColor: context.colors.tint,
                onPressed: () => favorites.toggle(property.id),
              ),
            ),
          );
      },
      child: FadeSlideIn(
        index: index,
        child: PropertyCard(
          property: property,
          heroTag: 'favorites-${property.id}',
          onTap: () => AppRoutes.openPropertyDetails(
            context,
            property,
            heroTag: 'favorites-${property.id}',
          ),
        ),
      ),
    );
  }
}

class _RemoveBackground extends StatelessWidget {
  final Alignment alignment;

  const _RemoveBackground({required this.alignment});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: context.colors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline, color: context.colors.error),
          SizedBox(height: 4),
          Text(
            'Remove',
            style: TextStyle(color: context.colors.error, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Figma empty state: house emblem with a heart badge, message and
/// "Explore Properties" (opens the Search tab).
class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(40, 60, 40, AppSizes.navBarClearance),
      child: Column(
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: context.colors.tint,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: Icon(
                    Icons.home_outlined,
                    size: 44,
                    color: context.colors.primary,
                  ),
                ),
                Positioned(
                  right: 22,
                  bottom: 22,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: context.colors.tint,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: context.colors.surface,
                        width: 3,
                      ),
                    ),
                    child: Icon(
                      Icons.favorite_border,
                      size: 16,
                      color: context.colors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Your next home starts here',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'No saved properties yet. Tap the heart on a home you love to '
            'find it here later.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: context.colors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: 240,
            child: CustomButton(
              label: 'Explore Properties',
              icon: Icons.search,
              onPressed: () =>
                  context.read<MainTabController>().goTo(MainTab.search),
            ),
          ),
        ],
      ),
    );
  }
}
