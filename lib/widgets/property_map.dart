import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/property_model.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../utils/property_locations.dart';

/// Map settings shared by every map in the app.
class MapTiles {
  MapTiles._();

  /// OpenStreetMap's free tile server (no API key). Their usage policy asks
  /// apps to send their own name, see [userAgent], and to credit the map
  /// data ("© OpenStreetMap contributors" in the corner of every map).
  static const String url = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgent = 'com.propmap.propmap';

  /// Tests have no internet, so they switch the map pictures off; pins and
  /// everything else still work.
  static bool enabled = true;
}

/// A map with one green pin per property.
///
/// The camera starts so that every pin is visible. [interactive] false makes
/// a still picture (used by the small map card); the full map can be
/// dragged and zoomed.
class PropertyMapView extends StatelessWidget {
  final List<Property> properties;
  final String? selectedId;
  final ValueChanged<Property>? onPinTap;
  final VoidCallback? onMapTap;
  final bool interactive;
  final MapController? controller;

  /// Shown when there are no pins (e.g. the chosen city's centre).
  final LatLng? fallbackCenter;

  /// Space kept clear around the pins when fitting them on screen.
  final EdgeInsets fitPadding;

  const PropertyMapView({
    super.key,
    required this.properties,
    this.selectedId,
    this.onPinTap,
    this.onMapTap,
    this.interactive = true,
    this.controller,
    this.fallbackCenter,
    this.fitPadding = const EdgeInsets.all(48),
  });

  /// Camera position that shows all [points] (or [fallback] when empty).
  static ({LatLng center, double zoom, CameraFit? fit}) cameraFor(
    List<LatLng> points, {
    LatLng? fallback,
    EdgeInsets padding = const EdgeInsets.all(48),
  }) {
    if (points.isEmpty) {
      final center = fallback ?? PropertyLocations.pakistan;
      return (
        center: center,
        zoom: center == PropertyLocations.pakistan ? 5 : 11,
        fit: null,
      );
    }
    if (points.length == 1) return (center: points.first, zoom: 13, fit: null);
    return (
      center: points.first,
      zoom: 11,
      fit: CameraFit.coordinates(
        coordinates: points,
        padding: padding,
        maxZoom: 14,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final points = [for (final p in properties) PropertyLocations.of(p)];
    final camera = cameraFor(
      points,
      fallback: fallbackCenter,
      padding: fitPadding,
    );

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: camera.center,
        initialZoom: camera.zoom,
        initialCameraFit: camera.fit,
        minZoom: 3,
        maxZoom: 18,
        backgroundColor: context.isDarkMode
            ? const Color(0xFF1F2937)
            : const Color(0xFFEFF3EE),
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: onMapTap == null ? null : (_, _) => onMapTap!(),
      ),
      children: [
        if (MapTiles.enabled)
          TileLayer(
            urlTemplate: MapTiles.url,
            userAgentPackageName: MapTiles.userAgent,
          ),
        MarkerLayer(
          markers: [
            for (final (i, property) in properties.indexed)
              Marker(
                point: points[i],
                width: 44,
                height: 44,
                alignment: Alignment.topCenter, // the pin's tip is the spot
                child: MapPin(
                  selected: property.id == selectedId,
                  label: property.title,
                  onTap: onPinTap == null ? null : () => onPinTap!(property),
                ),
              ),
          ],
        ),
        const MapAttribution(),
      ],
    );
  }
}

/// Green map pin; bigger and darker when [selected].
class MapPin extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback? onTap;

  const MapPin({
    super.key,
    this.selected = false,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pin = AnimatedScale(
      scale: selected ? 1.25 : 1,
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.bottomCenter,
      child: Icon(
        Icons.location_on,
        size: 40,
        color: selected ? const Color(0xFF14532D) : context.colors.primary,
        shadows: const [
          Shadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
    );
    if (onTap == null) return pin;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(onTap: onTap, child: pin),
    );
  }
}

/// "© OpenStreetMap contributors", required by OpenStreetMap.
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          '© OpenStreetMap contributors',
          style: TextStyle(fontSize: 9, color: Color(0xFF334155)),
        ),
      ),
    );
  }
}

/// The small map on Home and Search (Figma): a still map with pins, a city
/// chip and a "Map preview" chip. Tapping anywhere opens the full map.
class MapPreviewCard extends StatelessWidget {
  final List<Property> properties;
  final String label; // e.g. "Lahore" or "All cities"
  final VoidCallback onTap;
  final double height;

  const MapPreviewCard({
    super.key,
    required this.properties,
    required this.label,
    required this.onTap,
    this.height = 146,
  });

  @override
  Widget build(BuildContext context) {
    final count = properties.length;
    return Semantics(
      button: true,
      label:
          'Open property map, $count ${count == 1 ? 'property' : 'properties'}',
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
          border: Border.all(color: context.colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: PropertyMapView(
                  properties: properties,
                  interactive: false,
                  fitPadding: const EdgeInsets.fromLTRB(40, 44, 40, 24),
                ),
              ),
            ),
            Positioned(
              left: 10,
              top: 10,
              child: _MapChip(
                text: label,
                bold: true,
                color: context.colors.primary,
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: _MapChip(
                text: count == 0 ? 'Map preview' : 'Map preview · $count',
                icon: Icons.open_in_full_rounded,
                color: context.colors.textPrimary,
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapChip extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final bool bold;

  const _MapChip({
    required this.text,
    required this.color,
    this.icon,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(icon, size: 12, color: color),
          ],
        ],
      ),
    );
  }
}
