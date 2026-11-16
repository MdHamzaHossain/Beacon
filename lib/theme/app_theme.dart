import 'package:flutter/material.dart';

import 'theme_family.dart';

class AppTheme {
  final String name;
  final ThemeFamily family;

  final Color primary;
  final Color secondary;

  final Color background;
  final Color outline;
  final Color contrast;

  final Color success;
  final Color error;

  const AppTheme({
    required this.name,
    required this.family,

    required this.primary,
    required this.secondary,

    required this.background,
    required this.outline,
    required this.contrast,

    required this.success,
    required this.error,
  });
}
