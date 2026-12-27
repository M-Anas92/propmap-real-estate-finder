import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/property_model.dart';
import '../services/favorites_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'animations.dart';
import '../screens/property_details/widgets/purchase_request_sheet.dart';
import 'compare_button.dart';
import 'property_image.dart';
import '../theme/app_palette.dart';

/// The rounded property card used on Home, Search and Favorites.
///
/// Layout follows the Figma card: photo with a "For sale/For rent" badge and
/// a heart button, then price, title, location and beds/baths/area.
class PropertyCard extends StatelessWidget {
  final Property property;
  final VoidCallback onTap;

  /// Card width. Leave null to fill the available width (vertical lists);
  /// set it for horizontal carousels such as "Featured Properties".
  final double? width;

  /// When set, the photo "flies" into the Property Details screen.
  /// Each list uses its own prefix (e.g. 'search-p1') so no two cards on
  /// the same page share a tag.
  final String? heroTag;

  const PropertyCard({
    super.key,
    required this.property,
    required this.onTap,
    this.width,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: SizedBox(
        width: width,
        child: Material(
          color: context.colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
            side: BorderSide(color: context.colors.border),
          ),
          clipBehavior:
              Clip.antiAlias, // keeps the photo inside the rounded corners
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _CardImage(property: property, heroTag: heroTag),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                  child: _CardInfo(property: property),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardImage extends StatelessWidget {
  final Property property;
  final String? heroTag;

  const _CardImage({required this.property, this.heroTag});

  /// Wraps the photo in a [Hero] only when a tag was given.
  Widget _heroWrap(Widget image) {
    final tag = heroTag;
    return tag == null ? image : Hero(tag: tag, child: image);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 153, // photo height in the Figma card
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _heroWrap(
            // PropertyImage also shows photos uploaded by sellers, and a
            // neat placeholder instead of Flutter's red error box.
            PropertyImage(
              property.image,
              width: double.infinity,
              height: 153,
              semanticLabel: property.title,
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              ),
              child: Text(
                // A seller may mark a listing Sold or Rented.
                property.isAvailable
                    ? property.purposeLabel
                    : property.status.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              children: [
                CompareButton(property: property),
                const SizedBox(width: 8),
                FavoriteButton(propertyId: property.id),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardInfo extends StatelessWidget {
  final Property property;

  const _CardInfo({required this.property});

  @override
  Widget build(BuildContext context) {
    final isPlot = property.propertyType == PropertyType.plot;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Price with the Buy / Rent request button beside it.
        Row(
          children: [
            Expanded(
              child: Text(
                property.formattedPrice,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.colors.primary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 34,
              child: FilledButton(
                // Disabled (greyed out) once the seller marks it Sold/Rented.
                onPressed: property.isAvailable
                    ? () => showPurchaseRequestSheet(context, property)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: context.colors.tint,
                  foregroundColor: context.colors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(
                  !property.isAvailable
                      ? property.status.label
                      : (property.isForRent ? 'Rent' : 'Buy'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          property.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 16,
              color: context.colors.textSecondary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                property.fullLocation,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Plots have no rooms, so only the area is shown for them.
        // Always one line (texts shrink with "..."), so every card in a
        // list has the same height.
        Row(
          children: [
            if (!isPlot) ...[
              Flexible(
                child: _Spec(
                  icon: Icons.bed_outlined,
                  text: '${property.bedrooms} beds',
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: _Spec(
                  icon: Icons.bathtub_outlined,
                  text: '${property.bathrooms} baths',
                ),
              ),
              const SizedBox(width: 12),
            ],
            Flexible(
              child: _Spec(icon: Icons.square_foot, text: property.area),
            ),
          ],
        ),
      ],
    );
  }
}

class _Spec extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Spec({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: context.colors.textSecondary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Round heart button that adds/removes a property from favorites.
///
/// It "watches" [FavoritesService], so it redraws itself whenever favorites
/// change anywhere in the app. Reused on the Details screen too.
class FavoriteButton extends StatelessWidget {
  final String propertyId;
  final double size;

  const FavoriteButton({super.key, required this.propertyId, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesService>();
    final isFavorite = favorites.isFavorite(propertyId);

    return Material(
      color: isFavorite ? context.colors.tint : context.colors.surface,
      animationDuration: AppMotion.medium,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () async {
          final added = await favorites.toggle(propertyId);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  added ? 'Added to favorites' : 'Removed from favorites',
                ),
                duration: const Duration(seconds: 1),
              ),
            );
        },
        child: SizedBox(
          width: size,
          height: size,
          // The heart pops in with a small bounce when it changes.
          child: AnimatedSwitcher(
            duration: AppMotion.medium,
            switchInCurve: AppMotion.pop,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              key: ValueKey(isFavorite),
              color: context.colors.primary,
              size: size * 0.55,
              semanticLabel: isFavorite
                  ? 'Remove from favorites'
                  : 'Add to favorites',
            ),
          ),
        ),
      ),
    );
  }
}
