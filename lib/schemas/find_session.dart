import 'package:cloud_firestore/cloud_firestore.dart';

import 'location_point.dart';

/// Where a Find Me request is in its life.
///
///   pending ──accept──▶ accepted ──stop──▶ ended
///      │
///      ├──decline──▶ declined
///      └──cancel───▶ cancelled
enum FindStatus { pending, accepted, declined, cancelled, ended }

/// A Find Me request and, once accepted, the live location sharing between
/// two people. Stored at `findSessions/{sessionId}`.
///
/// Locations live here (not on the user) so they are only visible to the two
/// people in the session, and only while it exists.
class FindSession {
  final String id;
  final String chatId;

  /// The person who tapped "Find Me".
  final String requesterId;

  /// The person being asked to share.
  final String targetId;

  final Map<String, String> memberNames;

  final FindStatus status;

  /// uid → latest location. Empty until the session is accepted.
  final Map<String, LocationPoint> locations;

  final DateTime? createdAt;

  const FindSession({
    required this.id,
    required this.chatId,
    required this.requesterId,
    required this.targetId,
    required this.memberNames,
    required this.status,
    required this.locations,
    this.createdAt,
  });

  List<String> get members => [requesterId, targetId];

  bool get isOpen =>
      status == FindStatus.pending || status == FindStatus.accepted;

  String otherUid(String myUid) =>
      myUid == requesterId ? targetId : requesterId;

  String otherName(String myUid) => memberNames[otherUid(myUid)] ?? 'Unknown';

  LocationPoint? locationOf(String uid) => locations[uid];

  factory FindSession.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    final rawLocations = Map<String, dynamic>.from(data['locations'] ?? {});

    final locations = <String, LocationPoint>{};
    rawLocations.forEach((uid, value) {
      if (value is Map && value['lat'] != null && value['lng'] != null) {
        locations[uid] = LocationPoint.fromMap(
          Map<String, dynamic>.from(value),
        );
      }
    });

    return FindSession(
      id: doc.id,
      chatId: (data['chatId'] as String?) ?? '',
      requesterId: (data['requesterId'] as String?) ?? '',
      targetId: (data['targetId'] as String?) ?? '',
      memberNames: Map<String, String>.from(data['memberNames'] ?? const {}),
      status: FindStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => FindStatus.ended,
      ),
      locations: locations,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
