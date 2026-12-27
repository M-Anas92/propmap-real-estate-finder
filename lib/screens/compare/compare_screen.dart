import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/property_model.dart';
import '../../routes/app_routes.dart';
import '../../services/compare_service.dart';
import '../../theme/app_palette.dart';
import '../../widgets/animations.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/property_image.dart';

/// "Compare Properties": up to 3 properties side by side.
///
/// Rows show the same information for every property; the best value in
/// Price, Bedrooms, Bathrooms and Area is highlighted in green. On narrow
/// phones the table scrolls sideways.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  static const double _labelWidth = 104;
  static const double _columnWidth = 150;

  Future<void> _confirmClear(BuildContext context) async {
    final compare = context.read<CompareService>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear comparison?'),
        content: const Text('All selected properties will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (ok == true) compare.clear();
  }

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareService>();
    final properties = compare.properties;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Compare Properties',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (properties.isNotEmpty)
            TextButton(
              onPressed: () => _confirmClear(context),
              child: const Text('Clear All'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SmoothSwitcher(
        child: properties.isEmpty
            ? Padding(
                key: const ValueKey('empty'),
                padding: const EdgeInsets.all(24),
                child: EmptyState(
                  icon: Icons.compare_arrows,
                  title: 'Nothing to compare yet',
                  message:
                      'Tap the compare icon on up to 3 property cards, '
                      'then come back here to see them side by side.',
                  actionLabel: 'Browse properties',
                  onAction: () => Navigator.pop(context),
                ),
              )
            : ListView(
                key: const ValueKey('table'),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (properties.length == 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Add at least one more property to compare.',
                        style: TextStyle(color: context.colors.textSecondary),
                      ),
                    ),
                  // Sideways scrolling when 3 columns don't fit the screen.
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _CompareTable(
                      properties: properties,
                      labelWidth: _labelWidth,
                      columnWidth: _columnWidth,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Green cells show the best value. Area is compared in '
                    'square feet (1 Marla = 225 sq ft).',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The comparison grid: a header with photos, then one row per detail.
class _CompareTable extends StatelessWidget {
  final List<Property> properties;
  final double labelWidth;
  final double columnWidth;

  const _CompareTable({
    required this.properties,
    required this.labelWidth,
    required this.columnWidth,
  });

  /// IDs of the properties holding the best value, or none when all values
  /// are equal (then nothing stands out) or there is only one property.
  Set<String> _best(int Function(Property p) value, {bool lowest = false}) {
    if (properties.length < 2) return {};
    final values = properties.map(value).toList();
    final target = lowest
        ? values.reduce((a, b) => a < b ? a : b)
        : values.reduce((a, b) => a > b ? a : b);
    if (values.every((v) => v == target)) return {};
    return {
      for (final p in properties)
        if (value(p) == target) p.id,
    };
  }

  @override
  Widget build(BuildContext context) {
    // Prices are only comparable when all are for sale or all for rent.
    final samePurpose = properties.map((p) => p.purpose).toSet().length == 1;
    final cheapest = samePurpose
        ? _best((p) => p.price, lowest: true)
        : <String>{};
    final mostBeds = _best((p) => p.bedrooms);
    final mostBaths = _best((p) => p.bathrooms);
    final largest = _best((p) => p.areaSqFt);

    // Every amenity offered by any of the properties, one row each.
    final amenities = <String>{
      for (final p in properties) ...p.features,
    }.toList();

    final rows = <Widget>[
      _row(context, 'Price', [
        for (final p in properties)
          _Cell(p.formattedPrice, best: cheapest.contains(p.id), bold: true),
      ]),
      _row(context, 'City', [for (final p in properties) _Cell(p.city)]),
      _row(context, 'Location', [
        for (final p in properties) _Cell(p.location),
      ]),
      _row(context, 'Type', [
        for (final p in properties) _Cell(p.propertyType.label),
      ]),
      _row(context, 'Purpose', [
        for (final p in properties) _Cell(p.isForRent ? 'Rent' : 'Buy'),
      ]),
      _row(context, 'Bedrooms', [
        for (final p in properties)
          _Cell(
            p.bedrooms == 0 ? '—' : '${p.bedrooms}',
            best: mostBeds.contains(p.id),
          ),
      ]),
      _row(context, 'Bathrooms', [
        for (final p in properties)
          _Cell(
            p.bathrooms == 0 ? '—' : '${p.bathrooms}',
            best: mostBaths.contains(p.id),
          ),
      ]),
      _row(context, 'Area', [
        for (final p in properties)
          _Cell(
            '${p.area}\n(${p.areaSqFt} sq ft)',
            best: largest.contains(p.id),
          ),
      ]),
      _sectionTitle(context, 'Amenities'),
      for (final amenity in amenities)
        _row(context, amenity, [
          for (final p in properties)
            _Cell.icon(available: p.features.contains(amenity)),
        ]),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: labelWidth),
            for (final p in properties)
              SizedBox(
                width: columnWidth,
                child: _PropertyHeader(property: p),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: rows),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, List<Widget> cells) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: labelWidth,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
            for (final cell in cells) SizedBox(width: columnWidth, child: cell),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Container(
      width: labelWidth + columnWidth * properties.length,
      color: context.colors.background,
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: context.colors.textPrimary,
        ),
      ),
    );
  }
}

/// Photo, title and a remove button at the top of each column.
class _PropertyHeader extends StatelessWidget {
  final Property property;

  const _PropertyHeader({required this.property});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: () => AppRoutes.openPropertyDetails(context, property),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: PropertyImage(
                    property.image,
                    width: double.infinity,
                    height: 92,
                    semanticLabel: property.title,
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Material(
                  color: context.colors.surface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () =>
                        context.read<CompareService>().remove(property.id),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: context.colors.error,
                        semanticLabel: 'Remove ${property.title}',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            property.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// One value in the table; green background when it is the best value.
class _Cell extends StatelessWidget {
  final String? text;
  final bool best;
  final bool bold;
  final bool? available; // for amenity rows: tick or dash

  const _Cell(this.text, {this.best = false, this.bold = false})
    : available = null;

  const _Cell.icon({required bool this.available})
    : text = null,
      best = false,
      bold = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Widget content = available == null
        ? Text(
            text!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold || best ? FontWeight.w700 : FontWeight.w400,
              color: best ? colors.primary : colors.textPrimary,
            ),
          )
        : Icon(
            available! ? Icons.check_circle : Icons.remove,
            size: 18,
            color: available! ? colors.primary : colors.textMuted,
            semanticLabel: available! ? 'Yes' : 'No',
          );

    return Container(
      color: best ? colors.tint : null,
      padding: const EdgeInsets.all(10),
      alignment: Alignment.centerLeft,
      child: best
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                content,
                const SizedBox(height: 2),
                Text(
                  'Best',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
              ],
            )
          : content,
    );
  }
}
