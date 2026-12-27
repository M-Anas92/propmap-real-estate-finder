import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../theme/app_palette.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/property_locations.dart';
import '../../../widgets/property_map.dart';
import '../location_picker_screen.dart';

/// "Map pin" part of the Add / Edit property form.
///
/// Optional: without a pin, buyers' maps show the listing's area. With a
/// pin they see the exact spot. The picker starts at the pin, or at the
/// typed area / chosen city.
class PinLocationField extends StatelessWidget {
  final LatLng? pin;
  final String? city;
  final String area;
  final ValueChanged<LatLng?> onChanged;

  const PinLocationField({
    super.key,
    required this.pin,
    required this.city,
    required this.area,
    required this.onChanged,
  });

  /// Pins further than this from the chosen city get a gentle warning.
  static const double farKm = 60;

  Future<void> _pick(BuildContext context) async {
    final LatLng start;
    final double zoom;
    final areaCenter = PropertyLocations.areaCenter(city, area);
    if (pin != null) {
      (start, zoom) = (pin!, 16);
    } else if (areaCenter != null) {
      (start, zoom) = (areaCenter, 15);
    } else if (city != null) {
      (start, zoom) = (PropertyLocations.cityCenter(city), 12);
    } else {
      (start, zoom) = (PropertyLocations.pakistan, 5);
    }
    final picked = await pickPinLocation(context, start: start, zoom: zoom);
    if (picked != null) onChanged(picked);
  }

  bool get _farFromCity {
    if (pin == null || city == null) return false;
    final center = PropertyLocations.cityCenters[city!.toLowerCase()];
    if (center == null) return false;
    return const Distance().as(LengthUnit.Kilometer, center, pin!) > farKm;
  }

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(
      fontSize: 13,
      height: 1.4,
      color: context.colors.textSecondary,
    );

    if (pin == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: context.colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Drop a pin so buyers see the exact spot on the map. '
              'Without a pin, the map shows the area only.',
              style: muted,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => _pick(context),
                icon: const Icon(Icons.add_location_alt_outlined, size: 20),
                label: const Text('Drop pin on map'),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 150,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            border: Border.all(color: context.colors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: IgnorePointer(
            child: FlutterMap(
              key: ValueKey(pin),
              options: MapOptions(
                initialCenter: pin!,
                initialZoom: 15,
                backgroundColor: context.isDarkMode
                    ? const Color(0xFF1F2937)
                    : const Color(0xFFEFF3EE),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                if (MapTiles.enabled)
                  TileLayer(
                    urlTemplate: MapTiles.url,
                    userAgentPackageName: MapTiles.userAgent,
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: pin!,
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: const MapPin(
                        label: 'Your property',
                        selected: true,
                      ),
                    ),
                  ],
                ),
                const MapAttribution(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.check_circle, size: 18, color: context.colors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Pin set · ${formatLatLng(pin!)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        if (_farFromCity)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'This pin is more than ${farKm.round()} km from $city. '
              'Check that it is on the right property.',
              style: TextStyle(fontSize: 12, color: context.colors.error),
            ),
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            TextButton.icon(
              onPressed: () => _pick(context),
              icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
              label: const Text('Move pin'),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => onChanged(null),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.error,
              ),
              icon: const Icon(Icons.location_off_outlined, size: 18),
              label: const Text('Remove pin'),
            ),
          ],
        ),
      ],
    );
  }
}
