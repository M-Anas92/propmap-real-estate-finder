import 'package:flutter/material.dart';

import '../models/property_model.dart';
import '../theme/app_palette.dart';

/// The "Buy | Rent" segmented switch used on Home and Search.
class PurposeToggle extends StatelessWidget {
  final PropertyPurpose value;
  final ValueChanged<PropertyPurpose> onChanged;

  const PurposeToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.colors.toggleTrack,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _segment(context, 'Buy', PropertyPurpose.buy),
          _segment(context, 'Rent', PropertyPurpose.rent),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, String label, PropertyPurpose purpose) {
    final selected = value == purpose;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: () => onChanged(purpose),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? context.colors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: selected
                    ? context.colors.onPrimary
                    : context.colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
