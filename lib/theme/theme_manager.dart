import 'package:flutter/material.dart';

import '../utils/log_category.dart';
import '../utils/logger.dart';

import 'app_theme.dart';
import 'themes.dart';

class ThemeManager extends ChangeNotifier {
  AppTheme _theme = Themes.tokyoNight;

  AppTheme get theme => _theme;

  void setTheme(AppTheme newTheme) {
    Logger.info(
      LogCategory.theme,
      'Theme changed from ${_theme.name} to ${newTheme.name}',
    );

    _theme = newTheme;

    notifyListeners();
  }
}
