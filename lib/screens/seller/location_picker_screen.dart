import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../utils/property_locations.dart';
import '../../widgets/property_map.dart';

/// Opens the pin picker. Returns the chosen spot, or null if the seller
/// went back without choosing.
Future<LatLng?> pickPinLocation(
  BuildContext context, {
  required LatLng start,
  required double zoom,
}) {
  return Navigator.push<LatLng>(
    context,
    MaterialPageRoute(
      builder: (_) => LocationPickerScreen(start: start, zoom: zoom),
    ),
  );
}

/// Full-screen map with a pin fixed in the middle: the seller drags the map
/// (or taps a spot) until the pin sits on the property, then taps
/// "Use this location". The map cannot leave Pakistan.
class LocationPickerScreen extends StatefulWidget {
  final LatLng start;
  final double zoom;

  const LocationPickerScreen({
    super.key,
    required this.start,
    required this.zoom,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final _controller = MapController();
  late final ValueNotifier<LatLng> _center = ValueNotifier(widget.start);

  @override
  void dispose() {
    _center.dispose();
    super.dispose();
  }

  void _zoom(double by) {
    final camera = _controller.camera;
    _controller.move(camera.center, camera.zoom + by);
  }

  /// 6 decimals = about 10 cm, more than enough for a house.
  static double _round(double v) => (v * 1e6).roundToDouble() / 1e6;

  void _confirm() {
    final c = _center.value;
    Navigator.pop(context, LatLng(_round(c.latitude), _round(c.longitude)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Drop pin on map')),
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter: widget.start,
                initialZoom: widget.zoom,
                minZoom: 4,
                maxZoom: 18,
                backgroundColor: context.isDarkMode
                    ? const Color(0xFF1F2937)
                    : const Color(0xFFEFF3EE),
                cameraConstraint: CameraConstraint.containCenter(
                  bounds: LatLngBounds(
                    const LatLng(
                      PropertyLocations.minLat,
                      PropertyLocations.minLng,
                    ),
                    const LatLng(
                      PropertyLocations.maxLat,
                      PropertyLocations.maxLng,
                    ),
                  ),
                ),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onPositionChanged: (camera, _) => _center.value = camera.center,
                // Tapping a spot moves it under the pin.
                onTap: (_, point) =>
                    _controller.move(point, _controller.camera.zoom),
              ),
              children: [
                if (MapTiles.enabled)
                  TileLayer(
                    urlTemplate: MapTiles.url,
                    userAgentPackageName: MapTiles.userAgent,
                  ),
                const MapAttribution(),
              ],
            ),
          ),
          // The pin stays in the middle; its tip marks the chosen spot.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -24),
                child: Icon(
                  Icons.location_on,
                  key: const ValueKey('picker-pin'),
                  size: 52,
                  color: context.colors.primary,
                  shadows: const [
                    Shadow(
                      color: Color(0x66000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 72,
            top: 16,
            child: _Card(
              child: Text(
                'Drag the map until the pin sits on your property. '
                'You can also tap a spot or zoom in.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: context.colors.textSecondary,
                ),
              ),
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
              child: _Card(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ValueListenableBuilder<LatLng>(
                      valueListenable: _center,
                      builder: (context, c, _) => Row(
                        children: [
                          Icon(
                            Icons.my_location,
                            size: 18,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatLatLng(c),
                            key: const ValueKey('picker-coordinates'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _confirm,
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Use this location'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "31.47000, 74.45600"
String formatLatLng(LatLng p) =>
    '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}';

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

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
