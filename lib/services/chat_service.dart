import 'package:cloud_firestore/cloud_firestore.dart';

import '../schemas/app_user.dart';
import '../schemas/chat.dart';
import '../schemas/message.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import 'push_service.dart';
import 'backend.dart';

/// Chats and messages.
///
///   chats/{uidA_uidB}                 → Chat (members, names, last message)
///   chats/{uidA_uidB}/messages/{id}   → Message
///
/// Every screen *listens* (snapshots) instead of loading once,
/// which is what keeps two phones in sync in real time.
class ChatService {
  static FirebaseFirestore get _db => Backend.firestore;

  static CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');

  static CollectionReference<Map<String, dynamic>> messagesOf(String chatId) =>
      _chats.doc(chatId).collection('messages');

  /// All my chats, newest first.
  static Stream<List<Chat>> chatsFor(String uid) {
    return _chats.where('members', arrayContains: uid).snapshots().map((snap) {
      final chats = snap.docs.map(Chat.fromDoc).toList();

      // Sorted here instead of in the query so no composite index is needed.
      chats.sort((a, b) {
        final at = a.lastMessageAt ?? DateTime(2000);
        final bt = b.lastMessageAt ?? DateTime(2000);
        return bt.compareTo(at);
      });

      return chats;
    });
  }

  static Stream<Chat?> watch(String chatId) {
    return _chats
        .doc(chatId)
        .snapshots()
        .map((doc) => doc.exists ? Chat.fromDoc(doc) : null);
  }

  /// Newest message first (the chat ListView is reversed).
  static Stream<List<Message>> messages(String chatId) {
    return messagesOf(chatId)
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((snap) => snap.docs.map(Message.fromDoc).toList());
  }

  /// Returns the chat between [me] and [other], creating it if needed.
  static Future<Chat> open(AppUser me, AppUser other) async {
    final id = Chat.idFor(me.uid, other.uid);
    final ref = _chats.doc(id);

    final existing = await ref.get();
    if (existing.exists) return Chat.fromDoc(existing);

    await ref.set({
      'members': [me.uid, other.uid],
      'memberNames': {me.uid: me.displayName, other.uid: other.displayName},
      'lastMessage': '',
      'lastSenderId': null,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    Logger.info(LogCategory.chat, 'Started chat with @${other.username}');

    return Chat.fromDoc(await ref.get());
  }

  static Future<void> sendText({
    required Chat chat,
    required AppUser me,
    required String text,
  }) async {
    final body = text.trim();
    if (body.isEmpty) return;

    final batch = _db.batch();

    batch.set(messagesOf(chat.id).doc(), {
      'senderId': me.uid,
      'text': body,
      'type': MessageType.text.name,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(_chats.doc(chat.id), {
      'lastMessage': body,
      'lastSenderId': me.uid,
      'lastMessageAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    Logger.debug(LogCategory.chat, 'Message sent in ${chat.id}');

    PushService.notify(
      toUid: chat.otherUid(me.uid),
      title: me.displayName,
      body: body,
      data: {'type': 'message', 'chatId': chat.id},
    );
  }
}
