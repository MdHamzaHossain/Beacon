import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'theme_family.dart';

ThemeData buildMaterialTheme(AppTheme theme) {
  final isDark = theme.family == ThemeFamily.dark;

  return ThemeData(
    useMaterial3: true,

    fontFamily: 'Nunito',

    brightness: isDark ? Brightness.dark : Brightness.light,

    scaffoldBackgroundColor: theme.background,

    colorScheme: ColorScheme(
      brightness: isDark ? Brightness.dark : Brightness.light,

      primary: theme.primary,
      secondary: theme.secondary,
      surface: theme.background,
      error: theme.error,

      onPrimary: theme.contrast,
      onSecondary: theme.contrast,
      onSurface: theme.contrast,
      onError: theme.contrast,
    ),
  );
}
