import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../schemas/app_user.dart';
import '../utils/constants.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import 'backend.dart';

class UsernameTakenException implements Exception {}

/// Profiles and usernames.
///
///   users/{uid}            → public profile (anyone signed in can read it, for search)
///   usernames/{username}   → { uid }  (one doc per name = names can't be taken twice)
///   pushTokens/{uid}       → { tokens: [...] }  (private: only you + the push Worker)
class UserService {
  static FirebaseFirestore get _db => Backend.firestore;

  static CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  static CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');

  /// Live profile. Emits null if the user has no profile yet
  /// (they signed up but haven't picked a username).
  static Stream<AppUser?> watch(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  static Future<AppUser?> get(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  /// Letters, numbers and underscores. Returns an error message or null.
  static String? validateUsername(String value) {
    final name = value.trim();

    if (name.length < AppConstants.usernameMinLength) {
      return 'At least ${AppConstants.usernameMinLength} characters.';
    }
    if (name.length > AppConstants.usernameMaxLength) {
      return 'At most ${AppConstants.usernameMaxLength} characters.';
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(name)) {
      return 'Only letters, numbers and _';
    }
    return null;
  }

  /// Claims the username and creates the profile in one transaction,
  /// so two people can't grab the same name at the same moment.
  static Future<void> createProfile({
    required String username,
    required String displayName,
    String? themeName,
  }) async {
    final user = Backend.auth.currentUser!;
    final name = username.trim();
    final key = name.toLowerCase();

    await _db.runTransaction((tx) async {
      final nameDoc = await tx.get(_usernames.doc(key));

      if (nameDoc.exists && nameDoc.data()?['uid'] != user.uid) {
        throw UsernameTakenException();
      }

      tx.set(_usernames.doc(key), {'uid': user.uid});

      tx.set(_users.doc(user.uid), {
        'username': name,
        'usernameLower': key,
        'displayName': displayName.trim().isEmpty ? name : displayName.trim(),
        'themeName': themeName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    Logger.info(LogCategory.auth, 'Profile created for @$name');
  }

  static Future<void> updateDisplayName(String displayName) async {
    final uid = Backend.auth.currentUser!.uid;
    await _users.doc(uid).update({'displayName': displayName.trim()});
  }

  /// Finds people whose username starts with [query]. Leaves out yourself.
  static Future<List<AppUser>> search(String query) async {
    final key = query.trim().replaceAll('@', '').toLowerCase();
    if (key.isEmpty) return [];

    final myUid = Backend.auth.currentUser?.uid;

    final result = await _users
        .where('usernameLower', isGreaterThanOrEqualTo: key)
        .where('usernameLower', isLessThan: '$key')
        .limit(20)
        .get();

    Logger.debug(
      LogCategory.database,
      'User search "$key" → ${result.docs.length} results',
    );

    return result.docs
        .map(AppUser.fromDoc)
        .where((u) => u.uid != myUid)
        .toList();
  }

  /// Saves the theme to the profile. Silently does nothing when signed out
  /// or before Firebase is set up - the theme is still saved on the device.
  static Future<void> saveTheme(String themeName) async {
    if (Firebase.apps.isEmpty) return;

    final uid = Backend.auth.currentUser?.uid;
    if (uid == null) return;

    try {
      await _users.doc(uid).update({'themeName': themeName});
    } catch (e) {
      Logger.warning(LogCategory.theme, 'Could not save theme to profile: $e');
    }
  }

  static Future<void> addPushToken(String token) async {
    final uid = Backend.auth.currentUser?.uid;
    if (uid == null) return;

    await _db.collection('pushTokens').doc(uid).set({
      'tokens': FieldValue.arrayUnion([token]),
    }, SetOptions(merge: true));
  }

  static Future<void> removePushToken(String token) async {
    final uid = Backend.auth.currentUser?.uid;
    if (uid == null) return;

    await _db.collection('pushTokens').doc(uid).set({
      'tokens': FieldValue.arrayRemove([token]),
    }, SetOptions(merge: true));
  }
}
