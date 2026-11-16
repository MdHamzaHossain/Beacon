import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'theme_family.dart';

class Themes {
  static const tokyoNight = AppTheme(
    name: 'Tokyo Night',
    family: ThemeFamily.dark,
    primary: Color(0xFF7AA2F7),
    secondary: Color(0xFFBB9AF7),
    background: Color(0xFF1A1B26),
    outline: Color(0xFF565F89),
    contrast: Color(0xFFC0CAF5),
    success: Color(0xFF9ECE6A),
    error: Color(0xFFF7768E),
  );

  static const dracula = AppTheme(
    name: 'Dracula',
    family: ThemeFamily.dark,
    primary: Color(0xFFBD93F9),
    secondary: Color(0xFFFF79C6),
    background: Color(0xFF282A36),
    outline: Color(0xFF6272A4),
    contrast: Color(0xFFF8F8F2),
    success: Color(0xFF50FA7B),
    error: Color(0xFFFF5555),
  );

  static const gruvboxDark = AppTheme(
    name: 'Gruvbox Dark',
    family: ThemeFamily.dark,
    primary: Color(0xFFD79921),
    secondary: Color(0xFF98971A),
    background: Color(0xFF282828),
    outline: Color(0xFF7C6F64),
    contrast: Color(0xFFEBDBB2),
    success: Color(0xFF8EC07C),
    error: Color(0xFFFB4934),
  );

  static const gruvboxLight = AppTheme(
    name: 'Gruvbox Light',
    family: ThemeFamily.light,
    primary: Color(0xFFD79921),
    secondary: Color(0xFF98971A),
    background: Color(0xFFFBF1C7),
    outline: Color(0xFFBDAE93),
    contrast: Color(0xFF3C3836),
    success: Color(0xFF689D6A),
    error: Color(0xFFCC241D),
  );

  static const nord = AppTheme(
    name: 'Nord',
    family: ThemeFamily.dark,
    primary: Color(0xFF88C0D0),
    secondary: Color(0xFF81A1C1),
    background: Color(0xFF2E3440),
    outline: Color(0xFF4C566A),
    contrast: Color(0xFFECEFF4),
    success: Color(0xFFA3BE8C),
    error: Color(0xFFBF616A),
  );

  static const nordLight = AppTheme(
    name: 'Nord Light',
    family: ThemeFamily.light,
    primary: Color(0xFF5E81AC),
    secondary: Color(0xFF81A1C1),
    background: Color(0xFFECEFF4),
    outline: Color(0xFFD8DEE9),
    contrast: Color(0xFF2E3440),
    success: Color(0xFFA3BE8C),
    error: Color(0xFFBF616A),
  );

  static const matrix = AppTheme(
    name: 'Matrix',
    family: ThemeFamily.dark,
    primary: Color(0xFF00FF41),
    secondary: Color(0xFF00CC33),
    background: Color(0xFF000000),
    outline: Color(0xFF003B00),
    contrast: Color(0xFFCCFFCC),
    success: Color(0xFF00FF41),
    error: Color(0xFFFF4444),
  );

  static const discord = AppTheme(
    name: 'Discord',
    family: ThemeFamily.dark,
    primary: Color(0xFF5865F2),
    secondary: Color(0xFF7289DA),
    background: Color(0xFF1E1F22),
    outline: Color(0xFF313338),
    contrast: Color(0xFFFFFFFF),
    success: Color(0xFF57F287),
    error: Color(0xFFED4245),
  );

  static const vscode = AppTheme(
    name: 'VS Code',
    family: ThemeFamily.dark,
    primary: Color(0xFF007ACC),
    secondary: Color(0xFF3794FF),
    background: Color(0xFF1E1E1E),
    outline: Color(0xFF3C3C3C),
    contrast: Color(0xFFD4D4D4),
    success: Color(0xFF89D185),
    error: Color(0xFFF14C4C),
  );

  static const solarizedDark = AppTheme(
    name: 'Solarized Dark',
    family: ThemeFamily.dark,
    primary: Color(0xFF268BD2),
    secondary: Color(0xFF2AA198),
    background: Color(0xFF002B36),
    outline: Color(0xFF073642),
    contrast: Color(0xFF93A1A1),
    success: Color(0xFF859900),
    error: Color(0xFFDC322F),
  );

  static const solarizedLight = AppTheme(
    name: 'Solarized Light',
    family: ThemeFamily.light,
    primary: Color(0xFF268BD2),
    secondary: Color(0xFF2AA198),
    background: Color(0xFFFDF6E3),
    outline: Color(0xFFEEE8D5),
    contrast: Color(0xFF586E75),
    success: Color(0xFF859900),
    error: Color(0xFFDC322F),
  );

  static const synthwave = AppTheme(
    name: 'Synthwave',
    family: ThemeFamily.dark,
    primary: Color(0xFFFF00FF),
    secondary: Color(0xFF00FFFF),
    background: Color(0xFF241734),
    outline: Color(0xFF8A2BE2),
    contrast: Color(0xFFFFFFFF),
    success: Color(0xFF39FF14),
    error: Color(0xFFFF3131),
  );

  static const miami = AppTheme(
    name: 'Miami',
    family: ThemeFamily.dark,
    primary: Color(0xFFFF6EC7),
    secondary: Color(0xFF00D4FF),
    background: Color(0xFF130F24),
    outline: Color(0xFF2A2053),
    contrast: Color(0xFFFFFFFF),
    success: Color(0xFF00FF88),
    error: Color(0xFFFF5F5F),
  );

  static const watermelon = AppTheme(
    name: 'Watermelon',
    family: ThemeFamily.light,
    primary: Color(0xFFE94F64),
    secondary: Color(0xFF6BCB77),
    background: Color(0xFFFFF7F7),
    outline: Color(0xFFFFD6D6),
    contrast: Color(0xFF2D2D2D),
    success: Color(0xFF6BCB77),
    error: Color(0xFFD7263D),
  );

  static const retrocast = AppTheme(
    name: 'Retrocast',
    family: ThemeFamily.dark,
    primary: Color(0xFFFFB347),
    secondary: Color(0xFF9B59B6),
    background: Color(0xFF1A1A2E),
    outline: Color(0xFF393E46),
    contrast: Color(0xFFF8F8F2),
    success: Color(0xFF50FA7B),
    error: Color(0xFFFF5555),
  );

  static const all = [
    tokyoNight,
    dracula,
    gruvboxDark,
    gruvboxLight,
    nord,
    nordLight,
    discord,
    vscode,
    matrix,
    solarizedDark,
    solarizedLight,
    synthwave,
    miami,
    watermelon,
    retrocast,
  ];
}
