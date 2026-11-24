import 'package:cloud_firestore/cloud_firestore.dart';

/// One location reading shared inside a find session.
class LocationPoint {
  final double latitude;
  final double longitude;

  /// How far off the reading might be, in meters.
  final double accuracy;

  /// Direction of travel in degrees from north, if the device is moving.
  final double? course;

  final DateTime? updatedAt;

  const LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.course,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'lat': latitude,
    'lng': longitude,
    'accuracy': accuracy,
    'course': course,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory LocationPoint.fromMap(Map<String, dynamic> map) {
    return LocationPoint(
      latitude: (map['lat'] as num).toDouble(),
      longitude: (map['lng'] as num).toDouble(),
      accuracy: ((map['accuracy'] as num?) ?? 0).toDouble(),
      course: (map['course'] as num?)?.toDouble(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
