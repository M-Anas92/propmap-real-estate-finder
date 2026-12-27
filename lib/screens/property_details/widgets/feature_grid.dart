import 'package:flutter/material.dart';

import '../../../models/property_model.dart';
import '../../../theme/app_palette.dart';

/// Two-column list of features, each with a matching icon (Figma
/// "Features & amenities").
class FeatureGrid extends StatelessWidget {
  final List<String> features;

  const FeatureGrid({super.key, required this.features});

  /// Picks an icon from words in the feature text, e.g. "Covered parking" -> car.
  static IconData iconFor(String feature) {
    final f = feature.toLowerCase();
    if (f.contains('parking') || f.contains('porch')) {
      return Icons.directions_car_outlined;
    }
    if (f.contains('lawn') || f.contains('garden') || f.contains('park')) {
      return Icons.park_outlined;
    }
    if (f.contains('security') || f.contains('gated') || f.contains('guard')) {
      return Icons.verified_user_outlined;
    }
    if (f.contains('kitchen')) return Icons.kitchen_outlined;
    if (f.contains('solar')) return Icons.solar_power_outlined;
    if (f.contains('power') ||
        f.contains('generator') ||
        f.contains('electric')) {
      return Icons.bolt_outlined;
    }
    if (f.contains('lift')) return Icons.elevator_outlined;
    if (f.contains('view')) return Icons.landscape_outlined;
    if (f.contains('furnished')) return Icons.chair_outlined;
    if (f.contains('air')) return Icons.ac_unit;
    if (f.contains('school')) return Icons.school_outlined;
    if (f.contains('gym')) return Icons.fitness_center;
    if (f.contains('terrace') || f.contains('balcony')) {
      return Icons.balcony_outlined;
    }
    if (f.contains('road') || f.contains('street')) return Icons.add_road;
    if (f.contains('mall') ||
        f.contains('commercial') ||
        f.contains('shopping')) {
      return Icons.storefront_outlined;
    }
    return Icons.check_circle_outline;
  }

  @override
  Widget build(BuildContext context) {
    // LayoutBuilder gives the available width so each item takes half.
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final feature in features)
              SizedBox(
                width: itemWidth,
                child: Row(
                  children: [
                    Icon(
                      iconFor(feature),
                      size: 18,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Owner initials avatar + name + "Property owner".
class OwnerTile extends StatelessWidget {
  final Property property;

  const OwnerTile({super.key, required this.property});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: context.colors.tint,
          child: Text(
            property.ownerInitials,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: context.colors.primary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                property.ownerName,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Property owner · Sample listing',
                style: TextStyle(
                  fontSize: 12,
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
