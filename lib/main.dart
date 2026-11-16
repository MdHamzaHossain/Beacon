import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'theme/material_theme.dart';
import 'theme/theme_manager.dart';
import 'utils/logger.dart';

void main() {
  FlutterError.onError = (details) {
    Logger.error(details.exceptionAsString(), details.exception, details.stack);
  };

  runZonedGuarded(
    () {
      runApp(const BeaconApp());
    },
    (error, stackTrace) {
      Logger.error('Uncaught Exception', error, stackTrace);
    },
  );
}

class BeaconApp extends StatelessWidget {
  const BeaconApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeManager(),
      child: Consumer<ThemeManager>(
        builder: (context, themeManager, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildMaterialTheme(themeManager.theme),
            home: const HomePage(),
          );
        },
      ),
    );
  }
}
