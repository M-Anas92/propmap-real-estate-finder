import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../../data/cities.dart';
import '../../models/property_model.dart';
import '../../models/search_filters.dart';
import '../../routes/app_routes.dart';
import '../../services/property_service.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../utils/property_locations.dart';
import '../../widgets/property_image.dart';
import '../../widgets/property_map.dart';
import '../../widgets/purpose_toggle.dart';

/// Opens the full property map, starting with [filters] (from Home or
/// Search). City and Buy/Rent can be changed on the map itself.
Future<void> openPropertyMap(
  BuildContext context, {
  SearchFilters filters = const SearchFilters(),
}) {
  return Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PropertyMapScreen(filters: filters),
    ),
  );
}

/// Full-screen map of the listings that match the chosen city and Buy/Rent
/// (plus any other Search filters that were on). Tap a pin to see the
/// property, then "View details" to open it.
class PropertyMapScreen extends StatefulWidget {
  final SearchFilters filters;

  const PropertyMapScreen({super.key, this.filters = const SearchFilters()});

  @override
  State<PropertyMapScreen> createState() => _PropertyMapScreenState();
}

class _PropertyMapScreenState extends State<PropertyMapScreen> {
  late String? _city = widget.filters.city;
  late PropertyPurpose _purpose = widget.filters.purpose;
  String? _selectedId;

  // A new map (and controller) whenever the filters change, so the camera
  // moves to show the new set of pins.
  MapController _controller = MapController();

  SearchFilters get _filters {
    final f = widget.filters;
    return SearchFilters(
      query: f.query,
      city: _city,
      purpose: _purpose,
      type: f.type,
      minPrice: f.minPrice,
      maxPrice: f.maxPrice,
      minBedrooms: f.minBedrooms,
      minBathrooms: f.minBathrooms,
      minAreaSqFt: f.minAreaSqFt,
      maxAreaSqFt: f.maxAreaSqFt,
      sort: f.sort,
    );
  }

  void _change({
    String? city,
    PropertyPurpose? purpose,
    bool allCities = false,
  }) {
    setState(() {
      if (allCities) {
        _city = null;
      } else if (city != null) {
        _city = city;
      }
      if (purpose != null) _purpose = purpose;
      _selectedId = null;
      _controller = MapController();
    });
  }

  void _zoom(double by) {
    final camera = _controller.camera;
    _controller.move(camera.center, camera.zoom + by);
  }

  @override
  Widget build(BuildContext context) {
    final results = _filters.filter(
      context.watch<PropertyService>().properties,
    );
    Property? selected;
    for (final p in results) {
      if (p.id == _selectedId) selected = p;
    }
    final otherFilters = widget.filters.activeLabels
        .where((l) => l != widget.filters.city)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Property map'),
            Text(
              '${results.length} ${results.length == 1 ? 'property' : 'properties'}'
              ' · ${_city ?? 'All cities'}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _FilterBar(
            city: _city,
            purpose: _purpose,
            onCity: (city) =>
                city == null ? _change(allCities: true) : _change(city: city),
            onPurpose: (purpose) => _change(purpose: purpose),
            otherFilters: otherFilters,
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: PropertyMapView(
                    key: ValueKey('$_city-$_purpose'),
                    controller: _controller,
                    properties: results,
                    selectedId: _selectedId,
                    fallbackCenter: _city == null
                        ? null
                        : PropertyLocations.cityCenter(_city),
                    fitPadding: const EdgeInsets.fromLTRB(56, 56, 96, 190),
                    onPinTap: (p) => setState(() => _selectedId = p.id),
                    onMapTap: () => setState(() => _selectedId = null),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 16,
                  child: Column(
                    children: [
                      _RoundButton(
                        icon: Icons.add,
                        tooltip: 'Zoom in',
                        onPressed: () => _zoom(1),
                      ),
                      const SizedBox(height: 8),
                      _RoundButton(
                        icon: Icons.remove,
                        tooltip: 'Zoom out',
                        onPressed: () => _zoom(-1),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: selected != null
                          ? _SelectedProperty(
                              key: ValueKey(selected.id),
                              property: selected,
                              onClose: () => setState(() => _selectedId = null),
                            )
                          : _Hint(
                              key: ValueKey('hint-${results.length}'),
                              empty: results.isEmpty,
                              city: _city,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// City chips and Buy/Rent above the map.
class _FilterBar extends StatelessWidget {
  final String? city;
  final PropertyPurpose purpose;
  final ValueChanged<String?> onCity;
  final ValueChanged<PropertyPurpose> onPurpose;
  final int otherFilters;

  const _FilterBar({
    required this.city,
    required this.purpose,
    required this.onCity,
    required this.onPurpose,
    required this.otherFilters,
  });

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, String? value) {
      final selected = city == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          onSelected: (_) => onCity(value),
        ),
      );
    }

    return Container(
      color: context.colors.surface,
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                chip('All cities', null),
                for (final c in propertyCities) chip(c, c),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PurposeToggle(value: purpose, onChanged: onPurpose),
          ),
          if (otherFilters > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                '+ $otherFilters more Search '
                '${otherFilters == 1 ? 'filter' : 'filters'} applied',
                style: TextStyle(
                  fontSize: 12,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      shape: const CircleBorder(),
      elevation: 3,
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: context.colors.primary),
        onPressed: onPressed,
      ),
    );
  }
}

/// Bottom note when no pin is chosen.
class _Hint extends StatelessWidget {
  final bool empty;
  final String? city;

  const _Hint({super.key, required this.empty, required this.city});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Row(
        children: [
          Icon(
            empty ? Icons.search_off : Icons.touch_app_outlined,
            color: context.colors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              empty
                  ? 'No properties match here. Try another city or '
                        'switch Buy / Rent.'
                  : 'Tap a pin to see the property. Some pins are the '
                        'exact spot set by the seller; others show the area.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: context.colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The property behind the tapped pin.
class _SelectedProperty extends StatelessWidget {
  final Property property;
  final VoidCallback onClose;

  const _SelectedProperty({
    super.key,
    required this.property,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                child: PropertyImage(property.image, width: 76, height: 76),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      property.formattedPrice,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.colors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      property.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${property.fullLocation} · '
                      '${property.bedrooms > 0 ? '${property.bedrooms} beds' : property.area}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          property.hasExactLocation
                              ? Icons.push_pin
                              : Icons.blur_circular,
                          size: 13,
                          color: context.colors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          property.hasExactLocation
                              ? 'Exact location'
                              : 'Approximate area',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              onPressed: () => AppRoutes.openPropertyDetails(context, property),
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: const Text('View details'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}
