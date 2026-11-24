import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

import '../schemas/location_point.dart';
import '../utils/constants.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';

/// Why we can't get a location, if we can't.
enum LocationProblem {
  /// Location is switched off for the whole device (Windows: Settings → Privacy → Location).
  serviceOff,

  /// The user said no.
  denied,

  /// The user said "never ask again" - only the system settings can fix it.
  deniedForever,
}

/// Talks to the device's location and compass hardware.
///
///   Position: geolocator → Android GPS, Windows Location service, browser geolocation
///   Heading:  flutter_compass → phone magnetometer (Android/iOS only)
class LocationService {
  /// Asks for permission if needed. Returns null when everything is fine.
  static Future<LocationProblem?> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      Logger.warning(LogCategory.location, 'Location services are off');
      return LocationProblem.serviceOff;
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    switch (permission) {
      case LocationPermission.denied:
        Logger.warning(LogCategory.location, 'Location permission denied');
        return LocationProblem.denied;
      case LocationPermission.deniedForever:
        Logger.warning(
          LogCategory.location,
          'Location permission denied forever',
        );
        return LocationProblem.deniedForever;
      default:
        return null;
    }
  }

  static Future<void> openSettings(LocationProblem problem) async {
    if (problem == LocationProblem.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  /// Live position updates. Call [ensurePermission] first.
  static Stream<LocationPoint> positions() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: AppConstants.locationDistanceFilter,
      ),
    ).map(_toPoint);
  }

  /// Only phones have a magnetometer plugin we can use.
  static bool get platformHasCompass =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Which way the device is facing, in degrees from north.
  /// Emits null values (or nothing) when there is no magnetometer.
  static Stream<double?> headings() {
    if (!platformHasCompass) return const Stream.empty();

    final events = FlutterCompass.events;
    if (events == null) return const Stream.empty();

    return events.map((event) => event.heading);
  }

  static LocationPoint _toPoint(Position p) {
    // A GPS "heading" only means something while you're actually moving.
    final moving = p.speed > 0.7 && p.heading >= 0;

    return LocationPoint(
      latitude: p.latitude,
      longitude: p.longitude,
      accuracy: p.accuracy,
      course: moving ? p.heading : null,
      updatedAt: p.timestamp,
    );
  }
}
