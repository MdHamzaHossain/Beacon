import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'pages/login_page.dart';
import 'pages/navigator_page.dart';
import 'pages/profile_error_page.dart';
import 'pages/setup_page.dart';
import 'pages/username_page.dart';
import 'services/account_manager.dart';
import 'services/push_service.dart';
import 'services/tracking_manager.dart';
import 'theme/material_theme.dart';
import 'theme/theme_manager.dart';
import 'utils/log_category.dart';
import 'utils/logger.dart';
import 'widgets/app_logo.dart';

void main() {
  FlutterError.onError = (details) {
    Logger.error(
      LogCategory.system,
      'Flutter framework exception',
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      final themeManager = await ThemeManager.load();
      final firebaseError = await _startFirebase();

      runApp(
        BeaconApp(themeManager: themeManager, firebaseError: firebaseError),
      );
    },
    (error, stackTrace) {
      Logger.critical(
        LogCategory.system,
        'Uncaught exception',
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}

/// Returns null when Firebase is ready, otherwise what went wrong.
Future<String?> _startFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await PushService.init();

    Logger.info(LogCategory.app, 'Firebase ready');
    return null;
  } catch (e) {
    Logger.error(LogCategory.app, 'Firebase not available', error: e);
    return e.toString();
  }
}

/// The provider tree. Everything here sits ABOVE MaterialApp,
/// so every page - including pushed ones - can read it.
///
///   ThemeManager     current theme             (always)
///   AccountManager   who's signed in + profile (when Firebase works)
///   TrackingManager  my GPS, shared with accepted sessions
class BeaconApp extends StatelessWidget {
  final ThemeManager themeManager;
  final String? firebaseError;

  const BeaconApp({super.key, required this.themeManager, this.firebaseError});

  @override
  Widget build(BuildContext context) {
    final firebaseReady = firebaseError == null;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeManager),

        if (firebaseReady) ...[
          ChangeNotifierProvider(
            create: (_) => AccountManager(themeManager: themeManager),
          ),
          ChangeNotifierProxyProvider<AccountManager, TrackingManager>(
            create: (_) => TrackingManager(),
            update: (_, account, tracking) =>
                tracking!..setUser(account.me?.uid),
          ),
        ],
      ],

      child: Consumer<ThemeManager>(
        builder: (context, themeManager, child) {
          return MaterialApp(
            title: 'Beacon',
            debugShowCheckedModeBanner: false,
            theme: buildMaterialTheme(themeManager.theme),
            home: firebaseReady
                ? const AuthGate()
                : SetupPage(error: firebaseError!),
          );
        },
      ),
    );
  }
}

/// Picks the first screen from the account status:
///
///   loading      → logo splash
///   signedOut    → LoginPage
///   needsProfile → UsernamePage   (first sign-in: pick @username)
///   ready        → NavigatorPage  (the app)
///   error        → ProfileErrorPage (Firestore refused / unreachable, with the fix)
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AccountManager>().status;

    switch (status) {
      case AccountStatus.loading:
        return const Scaffold(body: Center(child: AppLogo(size: 96)));
      case AccountStatus.signedOut:
        return const LoginPage();
      case AccountStatus.needsProfile:
        return const UsernamePage();
      case AccountStatus.ready:
        return const NavigatorPage();
      case AccountStatus.error:
        return const ProfileErrorPage();
    }
  }
}
