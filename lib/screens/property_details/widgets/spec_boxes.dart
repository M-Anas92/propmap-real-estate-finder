import 'package:flutter/material.dart';

import '../../../models/property_model.dart';
import '../../../theme/app_palette.dart';

/// The three white boxes: Bedrooms / Bathrooms / Area.
/// Plots have no rooms, so they show Type / Purpose / Area instead.
class SpecBoxes extends StatelessWidget {
  final Property property;

  const SpecBoxes({super.key, required this.property});

  @override
  Widget build(BuildContext context) {
    final isPlot = property.propertyType == PropertyType.plot;

    final boxes = isPlot
        ? [
            const _SpecBox(
              icon: Icons.landscape_outlined,
              value: 'Plot',
              label: 'Type',
            ),
            _SpecBox(
              icon: Icons.sell_outlined,
              value: property.isForRent ? 'Rent' : 'Sale',
              label: 'Purpose',
            ),
            _SpecBox(
              icon: Icons.open_in_full,
              value: property.area,
              label: 'Area',
            ),
          ]
        : [
            _SpecBox(
              icon: Icons.bed_outlined,
              value: '${property.bedrooms}',
              label: 'Bedrooms',
            ),
            _SpecBox(
              icon: Icons.bathtub_outlined,
              value: '${property.bathrooms}',
              label: 'Bathrooms',
            ),
            _SpecBox(
              icon: Icons.open_in_full,
              value: property.area,
              label: 'Area',
            ),
          ];

    return Row(
      children: [
        for (var i = 0; i < boxes.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: boxes[i]),
        ],
      ],
    );
  }
}

class _SpecBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _SpecBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: context.colors.primary),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: context.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
