import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType {
  /// A normal chat message.
  text,

  /// "X sent a Find Me request" - shown as a card that opens the request.
  findRequest,
}

/// One message, stored at `chats/{chatId}/messages/{messageId}`.
class Message {
  final String id;
  final String senderId;
  final String text;
  final MessageType type;

  /// Set when [type] is [MessageType.findRequest].
  final String? sessionId;

  /// Null for a split second while the server timestamp is being written.
  final DateTime? createdAt;

  const Message({
    required this.id,
    required this.senderId,
    required this.text,
    required this.type,
    this.sessionId,
    this.createdAt,
  });

  factory Message.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return Message(
      id: doc.id,
      senderId: (data['senderId'] as String?) ?? '',
      text: (data['text'] as String?) ?? '',
      type: data['type'] == 'findRequest'
          ? MessageType.findRequest
          : MessageType.text,
      sessionId: data['sessionId'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
