import 'dart:math';

import 'package:geomag/geomag.dart';

import '../schemas/location_point.dart';

/// The two numbers the Compass and Radar are built on.
class Geo {
  static const _earthRadius = 6371000.0; // meters

  /// Straight-line distance in meters (haversine formula).
  static double distance(LocationPoint from, LocationPoint to) {
    final lat1 = _rad(from.latitude);
    final lat2 = _rad(to.latitude);
    final dLat = _rad(to.latitude - from.latitude);
    final dLng = _rad(to.longitude - from.longitude);

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLng / 2) * sin(dLng / 2);

    return _earthRadius * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  /// Direction from [from] to [to] in degrees, 0 = north, 90 = east.
  static double bearing(LocationPoint from, LocationPoint to) {
    final lat1 = _rad(from.latitude);
    final lat2 = _rad(to.latitude);
    final dLng = _rad(to.longitude - from.longitude);

    final y = sin(dLng) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLng);

    return (_deg(atan2(y, x)) + 360) % 360;
  }

  static final _geomag = GeoMag(); // World Magnetic Model 2025 (valid to 2030)

  /// How far magnetic north is from true north here, in degrees (east = +).
  ///
  /// A phone compass measures from MAGNETIC north, but [bearing] is from
  /// TRUE north. Without this correction the arrow is off by the local
  /// declination: ~1° in London, ~15° in Seattle, ~-10° in parts of Canada.
  static double declination(LocationPoint at) {
    return _geomag.calculate(at.latitude, at.longitude).dec;
  }

  /// "127 m" or "1.4 km".
  static String formatDistance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// 0° → "N", 135° → "SE" ...
  static String compassPoint(double degrees) {
    const points = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    return points[((degrees % 360) / 45).round() % 8];
  }

  static double _rad(double deg) => deg * pi / 180;
  static double _deg(double rad) => rad * 180 / pi;
}
