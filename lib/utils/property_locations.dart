import 'package:latlong2/latlong.dart';

import '../models/property_model.dart';

/// Where to put a listing's pin on the map.
///
/// A seller can drop an exact pin when adding a listing; that spot is used
/// as it is. Listings without one (all starter listings) show their *area*:
/// the centre of a known area, or the city centre for areas that are not in
/// the list, with a small fixed offset per listing so pins in the same area
/// do not cover each other. The map screens say which pins are approximate.
class PropertyLocations {
  PropertyLocations._();

  /// Centre of each city offered in the app.
  static const Map<String, LatLng> cityCenters = {
    'islamabad': LatLng(33.6844, 73.0479),
    'lahore': LatLng(31.5204, 74.3587),
    'karachi': LatLng(24.8607, 67.0011),
    'rawalpindi': LatLng(33.5651, 73.0169),
    'faisalabad': LatLng(31.4504, 73.1350),
  };

  /// Middle of Pakistan, used when a city is unknown.
  static const LatLng pakistan = LatLng(30.3753, 69.3451);

  /// Approximate centres of well-known areas, per city. Matching ignores
  /// case and looks for the key inside the listing's area name, so
  /// "Bahria Town, Sector C" matches "bahria town".
  static const Map<String, Map<String, LatLng>> _areas = {
    'lahore': {
      'dha phase 9': LatLng(31.4990, 74.4790),
      'dha phase 6': LatLng(31.4700, 74.4560),
      'dha phase 5': LatLng(31.4640, 74.4110),
      'dha': LatLng(31.4800, 74.4100),
      'bahria town': LatLng(31.3690, 74.1830),
      'gulberg': LatLng(31.5100, 74.3440),
      'johar town': LatLng(31.4690, 74.2728),
      'model town': LatLng(31.4840, 74.3260),
      'wapda town': LatLng(31.4320, 74.2650),
    },
    'islamabad': {
      'e-11': LatLng(33.6990, 72.9780),
      'f-11': LatLng(33.6830, 72.9900),
      'f-10': LatLng(33.6950, 73.0120),
      'f-7': LatLng(33.7210, 73.0560),
      'f-6': LatLng(33.7280, 73.0760),
      'g-13': LatLng(33.6490, 72.9680),
      'bahria enclave': LatLng(33.7020, 73.2160),
      'gulberg greens': LatLng(33.6040, 73.1520),
      'blue area': LatLng(33.7100, 73.0560),
      'dha': LatLng(33.5330, 73.1530),
    },
    'karachi': {
      'clifton': LatLng(24.8190, 67.0300),
      'dha phase 8': LatLng(24.7900, 67.0700),
      'dha': LatLng(24.8050, 67.0650),
      'gulshan': LatLng(24.9180, 67.0970),
      'bahria town': LatLng(25.0260, 67.3110),
      'north nazimabad': LatLng(24.9420, 67.0380),
    },
    'rawalpindi': {
      'bahria town': LatLng(33.4970, 73.0950),
      'gulraiz': LatLng(33.5900, 73.1280),
      'saddar': LatLng(33.5960, 73.0510),
      'satellite town': LatLng(33.6380, 73.0710),
    },
    'faisalabad': {
      'kohinoor': LatLng(31.4100, 73.0980),
      'eden valley': LatLng(31.4380, 73.1500),
      'canal road': LatLng(31.4380, 73.1500),
      "people's colony": LatLng(31.4100, 73.1110),
      'd ground': LatLng(31.4100, 73.1110),
      'madina town': LatLng(31.4200, 73.1150),
    },
  };

  /// The box a pin must be inside (Pakistan, with a little margin). The
  /// pin picker cannot leave it, and the Firestore rules check it too.
  static const double minLat = 23.5, maxLat = 37.5;
  static const double minLng = 60.5, maxLng = 77.5;

  static bool isInPakistan(double lat, double lng) =>
      lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng;

  /// Centre of [city], or [pakistan] when it is not known.
  static LatLng cityCenter(String? city) =>
      cityCenters[city?.trim().toLowerCase()] ?? pakistan;

  /// Centre of the [area] in [city] if it is a known area, else null.
  static LatLng? areaCenter(String? city, String area) {
    final known = _areas[city?.trim().toLowerCase()];
    if (known == null) return null;
    final name = area.trim().toLowerCase();
    // Longest key first, so "dha phase 6" wins over "dha".
    final keys = known.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final key in keys) {
      if (name.contains(key)) return known[key];
    }
    return null;
  }

  /// Where the pin of [property] goes: the seller's exact pin, or else an
  /// approximate spot in its area.
  static LatLng of(Property property) {
    if (property.hasExactLocation) {
      return LatLng(property.latitude!, property.longitude!);
    }
    final city = property.city.trim().toLowerCase();
    final area = property.location.trim().toLowerCase();
    LatLng? base;
    final known = _areas[city];
    if (known != null) {
      // Longest key first, so "dha phase 6" wins over "dha".
      final keys = known.keys.toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final key in keys) {
        if (area.contains(key)) {
          base = known[key];
          break;
        }
      }
    }
    final inArea = base != null;
    base ??= cityCenter(property.city);

    // Same listing -> same small offset every time (no randomness).
    var hash = 0;
    for (final unit in property.id.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    final spread = inArea ? 0.004 : 0.02; // about 400 m / 2 km
    final dLat = ((hash % 1000) / 1000 - 0.5) * spread;
    final dLng = (((hash ~/ 1000) % 1000) / 1000 - 0.5) * spread;
    return LatLng(base.latitude + dLat, base.longitude + dLng);
  }
}
