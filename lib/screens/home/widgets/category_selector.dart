import 'package:flutter/material.dart';

import '../../../models/property_model.dart';
import '../../../theme/app_palette.dart';

/// Icon used for each property type (shared with other screens).
IconData iconForType(PropertyType type) {
  switch (type) {
    case PropertyType.house:
      return Icons.home_outlined;
    case PropertyType.apartment:
      return Icons.apartment_outlined;
    case PropertyType.plot:
      return Icons.landscape_outlined;
    case PropertyType.commercial:
      return Icons.storefront_outlined;
  }
}

/// Houses / Apartments / Plots category buttons on the Home screen.
class CategorySelector extends StatelessWidget {
  final PropertyType? selected;
  final ValueChanged<PropertyType> onChanged;

  const CategorySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final type in PropertyTypeLabel.homeCategories) ...[
          if (type != PropertyTypeLabel.homeCategories.first)
            const SizedBox(width: 8),
          Expanded(
            child: _CategoryButton(
              type: type,
              selected: type == selected,
              onTap: () => onChanged(type),
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryButton extends StatelessWidget {
  final PropertyType type;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryButton({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? context.colors.primary
        : context.colors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? context.colors.tint : context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? context.colors.tint : context.colors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(iconForType(type), size: 18, color: color),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    type.pluralLabel,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? context.colors.primary
                          : context.colors.textPrimary,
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
