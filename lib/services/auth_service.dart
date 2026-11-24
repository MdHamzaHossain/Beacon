import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../utils/log_category.dart';
import '../utils/logger.dart';
import 'google_desktop_auth.dart';
import 'push_service.dart';
import 'backend.dart';

/// Signing in and out. Everything goes through Firebase Auth.
///
///   Email + password  → all platforms
///   Google            → web (popup), Android (Google sheet), Windows (system browser)
class AuthService {
  static FirebaseAuth get _auth => Backend.auth;

  static User? get currentUser => _auth.currentUser;

  /// The signed-in user's id. Only call this when someone is signed in.
  static String get uid => _auth.currentUser!.uid;

  static Stream<User?> authChanges() => _auth.authStateChanges();

  static Future<void> signUp({
    required String email,
    required String password,
  }) async {
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    Logger.info(LogCategory.auth, 'Account created');
  }

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    Logger.info(LogCategory.auth, 'Signed in with email');
  }

  static Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..setCustomParameters({'prompt': 'select_account'});

    if (kIsWeb) {
      await _auth.signInWithPopup(provider);
    } else if (defaultTargetPlatform == TargetPlatform.windows) {
      final credential = await GoogleDesktopAuth.signIn();
      await _auth.signInWithCredential(credential);
    } else {
      await _auth.signInWithProvider(provider);
    }

    Logger.info(LogCategory.auth, 'Signed in with Google');
  }

  /// Google sign-in is available on every platform we ship except
  /// Windows builds that are missing the desktop OAuth client in config.json.
  static bool get googleAvailable =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      (defaultTargetPlatform == TargetPlatform.windows &&
          GoogleDesktopAuth.isConfigured);

  static Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());

    Logger.info(LogCategory.auth, 'Password reset email sent');
  }

  static Future<void> signOut() async {
    await PushService.unregister();
    await _auth.signOut();

    Logger.info(LogCategory.auth, 'Signed out');
  }

  /// Turns Firebase's error codes into something a person can read.
  static String friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'That email address doesn\'t look right.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Wrong email or password.';
        case 'email-already-in-use':
          return 'An account already exists for that email.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'too-many-requests':
          return 'Too many attempts. Try again in a minute.';
        case 'network-request-failed':
          return 'No internet connection.';
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
        case 'web-context-canceled':
          return 'Sign-in was cancelled.';
        case 'account-exists-with-different-credential':
          return 'This email already uses a password. Sign in with email instead.';
      }
      return error.message ?? 'Sign-in failed (${error.code}).';
    }

    if (error is GoogleDesktopAuthException) return error.message;

    return 'Something went wrong. Please try again.';
  }
}
