import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/user_service.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';

import 'app_theme.dart';
import 'themes.dart';

/// Holds the current theme for the whole app.
///
/// The chosen theme is remembered in two places:
///   1. On this device (shared_preferences) so the app starts in the right theme.
///   2. On the signed-in user's profile (Firestore) so it follows them to other devices.
class ThemeManager extends ChangeNotifier {
  static const _prefsKey = 'theme_name';

  AppTheme _theme;

  ThemeManager._(this._theme);

  AppTheme get theme => _theme;

  /// Creates the manager with the theme saved on this device (if any).
  static Future<ThemeManager> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = Themes.byName(prefs.getString(_prefsKey));

      Logger.info(LogCategory.theme, 'Loaded saved theme: ${saved.name}');

      return ThemeManager._(saved);
    } catch (e, stack) {
      Logger.error(
        LogCategory.theme,
        'Could not load saved theme, using default',
        error: e,
        stackTrace: stack,
      );

      return ThemeManager._(Themes.fallback);
    }
  }

  /// Called by the user picking a theme.
  void setTheme(AppTheme newTheme) {
    if (newTheme.name == _theme.name) return;

    Logger.info(
      LogCategory.theme,
      'Theme changed from ${_theme.name} to ${newTheme.name}',
    );

    _theme = newTheme;
    notifyListeners();

    _saveLocally(newTheme);
    UserService.saveTheme(newTheme.name);
  }

  /// Called when the signed-in profile arrives with a theme from another device.
  /// Does not write back to the profile (it came from there).
  void applyFromProfile(String? themeName) {
    if (themeName == null) return;

    final theme = Themes.byName(themeName);
    if (theme.name == _theme.name) return;

    Logger.info(LogCategory.theme, 'Applied theme from profile: ${theme.name}');

    _theme = theme;
    notifyListeners();

    _saveLocally(theme);
  }

  Future<void> _saveLocally(AppTheme theme) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, theme.name);
    } catch (e, stack) {
      Logger.error(
        LogCategory.storage,
        'Could not save theme locally',
        error: e,
        stackTrace: stack,
      );
    }
  }
}
