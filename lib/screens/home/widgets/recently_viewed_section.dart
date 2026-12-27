import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/property_model.dart';
import '../../../routes/app_routes.dart';
import '../../../services/recently_viewed_service.dart';
import '../../../theme/app_palette.dart';
import '../../../widgets/animations.dart';
import '../../../widgets/property_image.dart';

/// "Recently Viewed" on Home: a sideways row of small cards for the last
/// properties the user opened, with View all. Shows a short hint when the
/// history is empty.
class RecentlyViewedSection extends StatelessWidget {
  const RecentlyViewedSection({super.key});

  @override
  Widget build(BuildContext context) {
    final properties = context.watch<RecentlyViewedService>().properties;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Recently Viewed',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
              if (properties.isNotEmpty)
                TextButton(
                  onPressed: () => AppRoutes.openRecentlyViewed(context),
                  child: const Text('View all'),
                ),
            ],
          ),
        ),
        SmoothSwitcher(
          child: properties.isEmpty
              ? Padding(
                  key: const ValueKey('empty'),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _EmptyHint(),
                )
              : SizedBox(
                  key: const ValueKey('list'),
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    itemCount: properties.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) => FadeSlideIn(
                      index: index,
                      offset: const Offset(32, 0),
                      child: _RecentCard(property: properties[index]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.border),
      ),
      child: Row(
        children: [
          Icon(Icons.history, color: context.colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Properties you open will appear here.',
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small horizontal card: photo on the left; title, location, price and
/// beds/baths on the right.
class _RecentCard extends StatelessWidget {
  final Property property;

  const _RecentCard({required this.property});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isPlot = property.propertyType == PropertyType.plot;
    final tag = 'home-recent-${property.id}';

    return PressableScale(
      child: SizedBox(
        width: 272,
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () =>
                AppRoutes.openPropertyDetails(context, property, heroTag: tag),
            child: Row(
              children: [
                Hero(
                  tag: tag,
                  child: PropertyImage(
                    property.image,
                    width: 96,
                    height: 112,
                    semanticLabel: property.title,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          property.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          property.fullLocation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          property.formattedPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isPlot
                              ? property.area
                              : '${property.bedrooms} beds · '
                                    '${property.bathrooms} baths',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
