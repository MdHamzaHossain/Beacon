import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/navigator_page.dart';
import 'theme/material_theme.dart';
import 'theme/theme_manager.dart';
import 'utils/log_category.dart';
import 'utils/logger.dart';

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
    () {
      runApp(const BeaconApp());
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

class BeaconApp extends StatelessWidget {
  const BeaconApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        Logger.info(LogCategory.theme, 'ThemeManager initialized');

        return ThemeManager();
      },

      child: Consumer<ThemeManager>(
        builder: (context, themeManager, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,

            theme: buildMaterialTheme(themeManager.theme),

            home: const NavigatorPage(),
          );
        },
      ),
    );
  }
}
