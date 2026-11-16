import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'themes.dart';

class ThemeManager extends ChangeNotifier {
  AppTheme _theme = Themes.tokyoNight;

  AppTheme get theme => _theme;

  void setTheme(AppTheme newTheme) {
    _theme = newTheme;
    notifyListeners();
  }
}
