import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'theme_family.dart';

/// Turns one of our 7-color [AppTheme]s into a full Flutter [ThemeData].
///
/// Material needs more color "roles" than we define, so the extra ones
/// (cards, inputs, nav bars) are mixed from background + contrast.
ThemeData buildMaterialTheme(AppTheme theme) {
  final isDark = theme.family == ThemeFamily.dark;
  final brightness = isDark ? Brightness.dark : Brightness.light;

  // Surfaces get slightly more "contrast" mixed in the higher they sit.
  Color surface(double amount) =>
      Color.lerp(theme.background, theme.contrast, amount)!;

  final colorScheme = ColorScheme(
    brightness: brightness,

    primary: theme.primary,
    onPrimary: readableOn(theme.primary, theme),
    primaryContainer: Color.lerp(theme.background, theme.primary, 0.25)!,
    onPrimaryContainer: theme.contrast,

    secondary: theme.secondary,
    onSecondary: readableOn(theme.secondary, theme),
    secondaryContainer: Color.lerp(theme.background, theme.secondary, 0.22)!,
    onSecondaryContainer: theme.contrast,

    tertiary: theme.success,
    onTertiary: readableOn(theme.success, theme),

    error: theme.error,
    onError: readableOn(theme.error, theme),

    surface: theme.background,
    onSurface: theme.contrast,
    onSurfaceVariant: Color.lerp(theme.contrast, theme.outline, 0.45)!,
    surfaceContainerLowest: theme.background,
    surfaceContainerLow: surface(0.03),
    surfaceContainer: surface(0.05),
    surfaceContainerHigh: surface(0.08),
    surfaceContainerHighest: surface(0.11),

    outline: theme.outline,
    outlineVariant: Color.lerp(theme.background, theme.outline, 0.6)!,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: theme.background,
    dividerColor: colorScheme.outlineVariant,

    appBarTheme: AppBarTheme(
      backgroundColor: theme.background,
      foregroundColor: theme.contrast,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Nunito',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: theme.contrast,
      ),
    ),

    cardTheme: CardThemeData(
      color: surface(0.06),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface(0.05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: theme.primary, width: 2),
      ),
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface(0.04),
      indicatorColor: colorScheme.primaryContainer,
      surfaceTintColor: Colors.transparent,
    ),

    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surface(0.04),
      indicatorColor: colorScheme.primaryContainer,
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface(0.04),
      surfaceTintColor: Colors.transparent,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: surface(0.06),
      surfaceTintColor: Colors.transparent,
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: surface(0.15),
      contentTextStyle: TextStyle(fontFamily: 'Nunito', color: theme.contrast),
      actionTextColor: theme.primary,
    ),

    chipTheme: ChipThemeData(
      backgroundColor: surface(0.06),
      side: BorderSide(color: colorScheme.outlineVariant),
    ),
  );
}

/// Picks whichever of the theme's background/contrast colors is easier to
/// read on top of [color]. Stops light text landing on light buttons.
Color readableOn(Color color, AppTheme theme) {
  final a = _contrastRatio(color, theme.background);
  final b = _contrastRatio(color, theme.contrast);

  return a >= b ? theme.background : theme.contrast;
}

double _contrastRatio(Color x, Color y) {
  final lx = x.computeLuminance();
  final ly = y.computeLuminance();

  final bright = lx > ly ? lx : ly;
  final dark = lx > ly ? ly : lx;

  return (bright + 0.05) / (dark + 0.05);
}
