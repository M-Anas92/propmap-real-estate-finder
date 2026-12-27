import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/property_model.dart';
import '../routes/app_routes.dart';
import '../services/compare_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_palette.dart';

/// Adds/removes [property] from the comparison and tells the user what
/// happened. Shared by the card button and the Property Details header.
void toggleCompare(BuildContext context, Property property) {
  final compare = context.read<CompareService>();
  final result = compare.toggle(property.id);
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();

  switch (result) {
    case CompareResult.added:
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Added to compare '
            '(${compare.count}/${CompareService.maxItems})',
          ),
          duration: const Duration(seconds: 2),
          action: compare.count >= 2
              ? SnackBarAction(
                  label: 'Compare',
                  onPressed: () => AppRoutes.openCompare(context),
                )
              : null,
        ),
      );
    case CompareResult.removed:
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Removed from compare'),
          duration: Duration(seconds: 1),
        ),
      );
    case CompareResult.full:
      messenger.showSnackBar(
        SnackBar(
          content: const Text(
            'You can compare up to 3 properties. '
            'Remove one to add another.',
          ),
          action: SnackBarAction(
            label: 'View',
            onPressed: () => AppRoutes.openCompare(context),
          ),
        ),
      );
  }
}

/// Round "compare" button shown on property photos, next to the heart.
/// Filled green when the property is in the comparison.
class CompareButton extends StatelessWidget {
  final Property property;
  final double size;

  const CompareButton({super.key, required this.property, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<CompareService>().contains(property.id);
    final colors = context.colors;

    return Material(
      color: selected ? colors.primary : colors.surface,
      shape: const CircleBorder(),
      animationDuration: AppMotion.medium,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => toggleCompare(context, property),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            selected ? Icons.check : Icons.compare_arrows,
            size: size * 0.5,
            color: selected ? colors.onPrimary : colors.primary,
            semanticLabel: selected ? 'Remove from compare' : 'Add to compare',
          ),
        ),
      ),
    );
  }
}
