import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../theme/theme_family.dart';
import '../theme/theme_manager.dart';
import '../theme/themes.dart';

/// Every theme as a little preview card. Tapping one switches instantly.
///
/// Used by the 🎨 bottom sheet (BeaconAppBar) and the Appearance page.
class ThemePicker extends StatelessWidget {
  final ScrollController? scrollController;

  /// Called after a theme is picked (the sheet uses it to close itself).
  final VoidCallback? onPicked;

  const ThemePicker({super.key, this.scrollController, this.onPicked});

  @override
  Widget build(BuildContext context) {
    final themeManager = context.watch<ThemeManager>();

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        const padding = 16.0;

        // As many ~200px cards per row as fit, at least one.
        final usable = (constraints.maxWidth - padding * 2).clamp(
          1.0,
          double.infinity,
        );
        final columns = (usable / 200).floor().clamp(1, 6);
        final cardWidth = (usable - spacing * (columns - 1)) / columns;

        return SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(padding),
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final theme in Themes.all)
                SizedBox(
                  width: cardWidth,
                  child: _ThemeCard(
                    theme: theme,
                    selected: theme.name == themeManager.theme.name,
                    onTap: () {
                      themeManager.setTheme(theme);
                      onPicked?.call();
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Opens the theme picker as a draggable bottom sheet.
void showThemeSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.95,
        builder: (context, controller) {
          return SafeArea(
            child: ThemePicker(
              scrollController: controller,
              onPicked: () => Navigator.pop(sheetContext),
            ),
          );
        },
      );
    },
  );
}

class _ThemeCard extends StatelessWidget {
  final AppTheme theme;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeCard({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // The card is drawn in ITS OWN colors, so it previews the theme.
    return Material(
      color: theme.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? theme.primary : theme.outline,
              width: selected ? 3 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      theme.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.contrast,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle
                        : theme.family == ThemeFamily.dark
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                    size: 18,
                    color: selected ? theme.primary : theme.outline,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Swatch(theme.primary),
                  _Swatch(theme.secondary),
                  _Swatch(theme.success),
                  _Swatch(theme.error),
                  _Swatch(theme.contrast),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final Color color;
  const _Swatch(this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
