import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/property_model.dart';
import '../../../models/search_filters.dart';
import '../../../theme/app_palette.dart';
import '../../../widgets/custom_button.dart';

/// The values edited in the Advanced Filters sheet.
class AdvancedFilterValues {
  final int? minBedrooms; // null = Any
  final int? minBathrooms; // null = Any
  final int? minAreaSqFt;
  final int? maxAreaSqFt;
  final SortOption sort;

  const AdvancedFilterValues({
    this.minBedrooms,
    this.minBathrooms,
    this.minAreaSqFt,
    this.maxAreaSqFt,
    this.sort = SortOption.newest,
  });

  /// How many advanced filters are switched on (sorting is not counted).
  int get activeCount => [
    minBedrooms,
    minBathrooms,
    minAreaSqFt ?? maxAreaSqFt,
  ].where((value) => value != null).length;
}

/// Opens the Advanced Filters bottom sheet. Returns the new values when the
/// user taps Apply Filters, or null if they close the sheet.
Future<AdvancedFilterValues?> showAdvancedFilters(
  BuildContext context,
  AdvancedFilterValues current,
) {
  return showModalBottomSheet<AdvancedFilterValues>(
    context: context,
    isScrollControlled: true, // lets the sheet grow when the keyboard opens
    showDragHandle: true,
    builder: (_) => _AdvancedFiltersSheet(initial: current),
  );
}

class _AdvancedFiltersSheet extends StatefulWidget {
  final AdvancedFilterValues initial;

  const _AdvancedFiltersSheet({required this.initial});

  @override
  State<_AdvancedFiltersSheet> createState() => _AdvancedFiltersSheetState();
}

class _AdvancedFiltersSheetState extends State<_AdvancedFiltersSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _minArea = TextEditingController(
    text: widget.initial.minAreaSqFt?.toString() ?? '',
  );
  late final _maxArea = TextEditingController(
    text: widget.initial.maxAreaSqFt?.toString() ?? '',
  );
  late int? _bedrooms = widget.initial.minBedrooms;
  late int? _bathrooms = widget.initial.minBathrooms;
  late SortOption _sort = widget.initial.sort;

  @override
  void dispose() {
    _minArea.dispose();
    _maxArea.dispose();
    super.dispose();
  }

  /// Clear All: back to Any / no area limits / Newest.
  void _clearAll() {
    setState(() {
      _bedrooms = null;
      _bathrooms = null;
      _sort = SortOption.newest;
      _minArea.clear();
      _maxArea.clear();
    });
  }

  void _apply() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      AdvancedFilterValues(
        minBedrooms: _bedrooms,
        minBathrooms: _bathrooms,
        minAreaSqFt: int.tryParse(_minArea.text),
        maxAreaSqFt: int.tryParse(_maxArea.text),
        sort: _sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the Apply button above the keyboard while typing an area.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Advanced Filters',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _clearAll,
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const _Label('Bedrooms'),
                _AtLeastChips(
                  options: const [1, 2, 3, 4],
                  selected: _bedrooms,
                  onChanged: (n) => setState(() => _bedrooms = n),
                ),
                const SizedBox(height: 18),
                const _Label('Bathrooms'),
                _AtLeastChips(
                  options: const [1, 2, 3],
                  selected: _bathrooms,
                  onChanged: (n) => setState(() => _bathrooms = n),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _AreaField(
                        label: 'Min area (sq ft)',
                        hint: 'No minimum',
                        controller: _minArea,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AreaField(
                        label: 'Max area (sq ft)',
                        hint: 'No maximum',
                        controller: _maxArea,
                        validator: (value) {
                          final min = int.tryParse(_minArea.text);
                          final max = int.tryParse(value ?? '');
                          if (min != null && max != null && max < min) {
                            return 'Must be ≥ min area';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const _Label('Sort by'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in SortOption.values)
                      _Chip(
                        label: option.label,
                        selected: _sort == option,
                        onTap: () => setState(() => _sort = option),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                CustomButton(
                  label: 'Apply Filters',
                  icon: Icons.tune,
                  onPressed: _apply,
                ),
              ],
            ),
          ),
        ),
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

/// "Any | 1+ | 2+ | 3+" chips for bedrooms and bathrooms.
class _AtLeastChips extends StatelessWidget {
  final List<int> options;
  final int? selected; // null = Any
  final ValueChanged<int?> onChanged;

  const _AtLeastChips({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(
          label: 'Any',
          selected: selected == null,
          onTap: () => onChanged(null),
        ),
        for (final n in options)
          _Chip(
            label: '$n+',
            selected: selected == n,
            onTap: () => onChanged(n),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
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

/// Number-only area input that shows the size in Marla below it,
/// for users who think in Marla rather than square feet.
class _AreaField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const _AreaField({
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
  });

  @override
  State<_AreaField> createState() => _AreaFieldState();
}

class _AreaFieldState extends State<_AreaField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  static String _marla(int sqFt) {
    final marla = sqFt / Property.sqFtPerMarla;
    final text = marla == marla.roundToDouble()
        ? marla.toStringAsFixed(0)
        : marla.toStringAsFixed(1);
    return '= $text Marla';
  }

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
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(7),
          ],
          validator: widget.validator,
          decoration: InputDecoration(
            hintText: widget.hint,
            helperText: value == null ? ' ' : _marla(value),
            helperStyle: TextStyle(color: context.colors.primary),
          ),
        ),
      ],
    );
  }
}
