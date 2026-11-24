import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../schemas/app_user.dart';
import '../theme/theme_manager.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import 'auth_service.dart';
import 'push_service.dart';
import 'user_service.dart';

enum AccountStatus {
  /// Waiting for Firebase to say who's signed in.
  loading,

  /// Nobody is signed in → LoginPage.
  signedOut,

  /// Signed in, but no username yet → UsernamePage.
  needsProfile,

  /// Signed in with a profile → the app.
  ready,

  /// Signed in, but the profile couldn't be loaded → ProfileErrorPage.
  /// (Before this existed, a Firestore error left you stuck on the login page.)
  error,
}

/// Who is using the app right now.
///
///   Firebase Auth ──user──▶ AccountManager ──profile──▶ [me]
///                              │
///                              ├─ applies the profile's theme
///                              └─ registers push for this device
///
/// Provided above MaterialApp so every page can do
/// `context.watch<AccountManager>().me`.
class AccountManager extends ChangeNotifier {
  final ThemeManager themeManager;

  AccountStatus status = AccountStatus.loading;
  AppUser? me;

  /// What went wrong when [status] is [AccountStatus.error].
  String? errorMessage;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<AppUser?>? _profileSub;
  String? _registeredUid;

  AccountManager({required this.themeManager}) {
    _authSub = AuthService.authChanges().listen(_onAuth);
  }

  /// Try loading the profile again (the error page's button).
  void retry() => _onAuth(AuthService.currentUser);

  void _onAuth(User? user) {
    _profileSub?.cancel();
    _profileSub = null;
    errorMessage = null;

    if (user == null) {
      me = null;
      _registeredUid = null;
      _set(AccountStatus.signedOut);
      return;
    }

    Logger.info(LogCategory.auth, 'Auth state: signed in');

    // Show the splash while the profile loads, instead of leaving the
    // login page up looking like nothing happened.
    _set(AccountStatus.loading);

    _profileSub = UserService.watch(user.uid).listen(
      (profile) {
        final first = me == null;
        me = profile;

        if (profile == null) {
          _set(AccountStatus.needsProfile);
          return;
        }

        if (first) themeManager.applyFromProfile(profile.themeName);

        if (_registeredUid != profile.uid) {
          _registeredUid = profile.uid;
          PushService.register(profile.uid);
        }

        _set(AccountStatus.ready);
      },
      onError: (Object e) {
        Logger.error(LogCategory.database, 'Profile listener failed', error: e);
        errorMessage = _explain(e);
        _set(AccountStatus.error);
      },
    );
  }

  static String _explain(Object e) {
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'Firestore refused to read your profile (permission-denied).\n\n'
              'The security rules are probably not deployed yet. '
              'In the project folder run:\n'
              'firebase deploy --only firestore:rules';
        case 'not-found':
          return "The Firestore database doesn't exist yet. Create it in the Firebase console "
              '(Build → Firestore Database).';
        case 'unavailable':
          return "Can't reach Firestore. Check your internet connection.";
      }
      return 'Firestore error (${e.code}): ${e.message}';
    }
    return e.toString();
  }

  void _set(AccountStatus value) {
    status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
