import 'package:cloud_firestore/cloud_firestore.dart';

/// A one-to-one conversation, stored at `chats/{chatId}`.
///
/// The chat id is the two user ids sorted and joined with "_",
/// so the same two people always end up in the same chat.
class Chat {
  final String id;

  /// Always exactly two user ids.
  final List<String> members;

  /// uid → display name, copied in so the chat list doesn't need extra reads.
  final Map<String, String> memberNames;

  final String lastMessage;
  final String? lastSenderId;
  final DateTime? lastMessageAt;

  const Chat({
    required this.id,
    required this.members,
    required this.memberNames,
    required this.lastMessage,
    this.lastSenderId,
    this.lastMessageAt,
  });

  /// The id of the person who isn't [myUid].
  String otherUid(String myUid) =>
      members.firstWhere((uid) => uid != myUid, orElse: () => myUid);

  String otherName(String myUid) => memberNames[otherUid(myUid)] ?? 'Unknown';

  static String idFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return ids.join('_');
  }

  factory Chat.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return Chat(
      id: doc.id,
      members: List<String>.from(data['members'] ?? const []),
      memberNames: Map<String, String>.from(data['memberNames'] ?? const {}),
      lastMessage: (data['lastMessage'] as String?) ?? '',
      lastSenderId: data['lastSenderId'] as String?,
      lastMessageAt: (data['lastMessageAt'] as Timestamp?)?.toDate(),
    );
  }
}
