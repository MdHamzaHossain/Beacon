import 'package:cloud_firestore/cloud_firestore.dart';

import '../schemas/app_user.dart';
import '../schemas/chat.dart';
import '../schemas/find_session.dart';
import '../schemas/location_point.dart';
import '../schemas/message.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import 'chat_service.dart';
import 'push_service.dart';
import 'backend.dart';

/// Find Me requests and live location sharing.
///
///   findSessions/{id} → FindSession (status + both people's latest location)
///
///   Sender                     Firestore                      Receiver
///   ──────                     ─────────                      ────────
///   request() ───────────────▶ status: pending ─────────────▶ RequestPage
///   WaitingPage ◀───────────── status: accepted ◀──────────── accept()
///   CompassPage ◀──────────── locations.{uid} ◀────────────▶ CompassPage
///   end() ───────────────────▶ status: ended ───────────────▶ "Sharing stopped"
class FindService {
  static FirebaseFirestore get _db => Backend.firestore;

  static CollectionReference<Map<String, dynamic>> get _sessions =>
      _db.collection('findSessions');

  static Stream<FindSession?> watch(String sessionId) {
    return _sessions
        .doc(sessionId)
        .snapshots()
        .map((doc) => doc.exists ? FindSession.fromDoc(doc) : null);
  }

  static Future<FindSession?> get(String sessionId) async {
    final doc = await _sessions.doc(sessionId).get();
    return doc.exists ? FindSession.fromDoc(doc) : null;
  }

  /// Every pending or active session I'm part of, newest first.
  static Stream<List<FindSession>> openSessionsFor(String uid) {
    return _sessions.where('members', arrayContains: uid).snapshots().map((
      snap,
    ) {
      final sessions = snap.docs
          .map(FindSession.fromDoc)
          .where((s) => s.isOpen)
          .toList();

      sessions.sort((a, b) {
        final at = a.createdAt ?? DateTime.now();
        final bt = b.createdAt ?? DateTime.now();
        return bt.compareTo(at);
      });

      return sessions;
    });
  }

  /// Sends a Find Me request to the other person in [chat].
  /// If one is already open between the two of you, that one is returned.
  static Future<String> request({
    required Chat chat,
    required AppUser me,
  }) async {
    final otherUid = chat.otherUid(me.uid);

    final existing = await _sessions
        .where('members', arrayContains: me.uid)
        .get();

    for (final doc in existing.docs) {
      final session = FindSession.fromDoc(doc);
      if (session.isOpen && session.members.contains(otherUid)) {
        Logger.info(LogCategory.tracking, 'Reusing open session ${doc.id}');
        return doc.id;
      }
    }

    final sessionRef = _sessions.doc();
    final batch = _db.batch();

    batch.set(sessionRef, {
      'chatId': chat.id,
      'requesterId': me.uid,
      'targetId': otherUid,
      'members': [me.uid, otherUid],
      'memberNames': chat.memberNames,
      'status': FindStatus.pending.name,
      'locations': <String, dynamic>{},
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(ChatService.messagesOf(chat.id).doc(), {
      'senderId': me.uid,
      'text': '📍 Find Me request',
      'type': MessageType.findRequest.name,
      'sessionId': sessionRef.id,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(_db.collection('chats').doc(chat.id), {
      'lastMessage': '📍 Find Me request',
      'lastSenderId': me.uid,
      'lastMessageAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    Logger.info(LogCategory.tracking, 'Find Me request sent: ${sessionRef.id}');

    PushService.notify(
      toUid: otherUid,
      title: '${me.displayName} wants to find you',
      body: 'Tap to accept or decline.',
      data: {'type': 'find', 'sessionId': sessionRef.id},
    );

    return sessionRef.id;
  }

  static Future<void> accept(FindSession session, AppUser me) async {
    await _setStatus(session.id, FindStatus.accepted);

    PushService.notify(
      toUid: session.otherUid(me.uid),
      title: '${me.displayName} accepted',
      body: 'Open Beacon to find them.',
      data: {'type': 'find', 'sessionId': session.id},
    );
  }

  static Future<void> decline(FindSession session, AppUser me) async {
    await _setStatus(session.id, FindStatus.declined);

    PushService.notify(
      toUid: session.otherUid(me.uid),
      title: '${me.displayName} declined your Find Me request',
      body: '',
      data: {'type': 'find', 'sessionId': session.id},
    );
  }

  static Future<void> cancel(String sessionId) =>
      _setStatus(sessionId, FindStatus.cancelled);

  /// Stops sharing for both people and wipes the stored locations.
  static Future<void> end(String sessionId) async {
    await _sessions.doc(sessionId).update({
      'status': FindStatus.ended.name,
      'locations': <String, dynamic>{},
      'updatedAt': FieldValue.serverTimestamp(),
    });

    Logger.info(LogCategory.tracking, 'Session ended: $sessionId');
  }

  static Future<void> updateMyLocation({
    required String sessionId,
    required String uid,
    required LocationPoint point,
  }) {
    return _sessions.doc(sessionId).update({'locations.$uid': point.toMap()});
  }

  static Future<void> _setStatus(String sessionId, FindStatus status) async {
    await _sessions.doc(sessionId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    Logger.info(LogCategory.tracking, 'Session $sessionId → ${status.name}');
  }
}
