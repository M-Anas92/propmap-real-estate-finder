import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/cities.dart';
import '../../../models/property_model.dart';
import '../../../utils/price_formatter.dart';
import '../../../widgets/purpose_toggle.dart';
import '../../home/widgets/category_selector.dart';
import '../../../theme/app_palette.dart';

/// The filter form of the Search screen (Figma "Search Properties"):
/// text search, city chips, Buy/Rent, property type, min/max price, and an
/// "Advanced filters" button (bedrooms, bathrooms, area, sorting).
///
/// It is "controlled": it only displays the values it is given and reports
/// changes through callbacks. The Search screen owns the state.
class SearchFilterForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController queryController;
  final TextEditingController minPriceController;
  final TextEditingController maxPriceController;
  final String? city;
  final PropertyPurpose purpose;
  final PropertyType? type;
  final int advancedCount; // advanced filters switched on (for the badge)
  final ValueChanged<String?> onCityChanged;
  final ValueChanged<PropertyPurpose> onPurposeChanged;
  final ValueChanged<PropertyType?> onTypeChanged;
  final VoidCallback onAdvancedPressed;
  final VoidCallback onSubmitted;

  /// Optional map card shown under the search field.
  final Widget? map;

  const SearchFilterForm({
    super.key,
    required this.formKey,
    required this.queryController,
    required this.minPriceController,
    required this.maxPriceController,
    required this.city,
    required this.purpose,
    required this.type,
    required this.advancedCount,
    required this.onCityChanged,
    required this.onPurposeChanged,
    required this.onTypeChanged,
    required this.onAdvancedPressed,
    required this.onSubmitted,
    this.map,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: queryController,
            textInputAction: TextInputAction.search,
            onFieldSubmitted: (_) => onSubmitted(),
            decoration: const InputDecoration(
              hintText: 'Search city or area',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          if (map != null) ...[const SizedBox(height: 16), map!],
          const SizedBox(height: 16),
          const _Label('City'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _CityChip(
                label: 'All cities',
                selected: city == null,
                onTap: () => onCityChanged(null),
              ),
              for (final c in propertyCities)
                _CityChip(
                  label: c,
                  selected: city == c,
                  onTap: () => onCityChanged(c),
                ),
            ],
          ),
          const SizedBox(height: 16),
          PurposeToggle(value: purpose, onChanged: onPurposeChanged),
          const SizedBox(height: 16),
          const _Label('Property type'),
          DropdownButtonFormField<PropertyType?>(
            initialValue: type,
            // A new key when the value changes from outside (e.g. Clear)
            // makes the dropdown show the new value.
            key: ValueKey(type),
            icon: const Icon(Icons.keyboard_arrow_down),
            borderRadius: BorderRadius.circular(16),
            decoration: InputDecoration(
              prefixIcon: Icon(
                type == null ? Icons.grid_view_outlined : iconForType(type!),
              ),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('All types')),
              for (final t in PropertyType.values)
                DropdownMenuItem(value: t, child: Text(t.pluralLabel)),
            ],
            onChanged: onTypeChanged,
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PriceField(
                  label: 'Min price (PKR)',
                  hint: 'No minimum',
                  controller: minPriceController,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PriceField(
                  label: 'Max price (PKR)',
                  hint: 'No maximum',
                  controller: maxPriceController,
                  // Max must not be lower than min.
                  validator: (value) {
                    final min = int.tryParse(minPriceController.text);
                    final max = int.tryParse(value ?? '');
                    if (min != null && max != null && max < min) {
                      return 'Must be ≥ min price';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Bedrooms, bathrooms, area and sorting live in a bottom sheet,
          // so the main form stays as short as the Figma design.
          OutlinedButton.icon(
            onPressed: onAdvancedPressed,
            icon: Icon(Icons.filter_list, color: context.colors.primary),
            label: Text(
              advancedCount == 0
                  ? 'Advanced filters'
                  : 'Advanced filters ($advancedCount)',
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: context.colors.textPrimary,
        ),
      ),
    );
  }
}

class _CityChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CityChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: context.colors.surface,
      selectedColor: context.colors.tint,
      side: BorderSide(
        color: selected ? context.colors.tint : context.colors.border,
      ),
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        color: selected ? context.colors.primary : context.colors.textSecondary,
      ),
    );
  }
}

/// Number-only price input that shows the amount in Lakh/Crore below it,
/// so "4500000" is easy to read as "45.00 Lakh".
class _PriceField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const _PriceField({
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
  });

  @override
  State<_PriceField> createState() => _PriceFieldState();
}

class _PriceFieldState extends State<_PriceField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh); // update the helper text
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final value = int.tryParse(widget.controller.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(widget.label),
        TextFormField(
          controller: widget.controller,
          keyboardType: TextInputType.number,
          // Only digits can be typed, so the value is always a valid number.
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
          validator: widget.validator,
          decoration: InputDecoration(
            hintText: widget.hint,
            helperText: value == null
                ? ' '
                : '= ${PriceFormatter.short(value)}',
            helperStyle: TextStyle(color: context.colors.primary),
          ),
        ),
      ],
    );
  }
}
