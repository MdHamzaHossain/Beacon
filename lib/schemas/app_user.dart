import 'package:cloud_firestore/cloud_firestore.dart';

/// A Beacon account, stored at `users/{uid}`.
class AppUser {
  final String uid;

  /// Unique handle people search for, shown as @username.
  final String username;

  /// Friendly name shown in chats. Defaults to the username.
  final String displayName;

  /// Name of the user's chosen theme (see Themes.byName).
  final String? themeName;

  /// True for accounts made by the seed script for demos.
  final bool isDemo;

  const AppUser({
    required this.uid,
    required this.username,
    required this.displayName,
    this.themeName,
    this.isDemo = false,
  });

  /// First letter for the avatar circle (runes keep emoji in one piece).
  String get initial => displayName.isEmpty
      ? '?'
      : String.fromCharCode(displayName.runes.first).toUpperCase();

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    final username = (data['username'] as String?) ?? 'unknown';

    return AppUser(
      uid: doc.id,
      username: username,
      displayName: (data['displayName'] as String?) ?? username,
      themeName: data['themeName'] as String?,
      isDemo: (data['isDemo'] as bool?) ?? false,
    );
  }
}
