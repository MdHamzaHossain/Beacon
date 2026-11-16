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
    contrast: Color(0xFFFBF1C7),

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
    contrast: Color(0xFF282828),

    success: Color(0xFF689D6A),
    error: Color(0xFFCC241D),
  );

  static const synthwave = AppTheme(
    name: "Synthwave",
    family: ThemeFamily.dark,

    primary: Color(0xFFFF00FF),
    secondary: Color(0xFF00FFFF),

    background: Color(0xFF241734),
    outline: Color(0xFF8A2BE2),
    contrast: Color(0xFFFFFFFF),

    success: Color(0xFF39FF14),
    error: Color(0xFFFF3131),
  );

  static const all = [
    tokyoNight,
    dracula,
    gruvboxDark,
    gruvboxLight,
    synthwave,
  ];
}
