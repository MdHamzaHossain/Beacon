import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/theme_manager.dart';
import '../theme/themes.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeManager = context.watch<ThemeManager>();

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView.builder(
        itemCount: Themes.all.length,
        itemBuilder: (context, index) {
          final theme = Themes.all[index];

          final selected = theme.name == themeManager.theme.name;

          return ListTile(
            title: Text(theme.name),

            subtitle: Row(
              children: [
                _swatch(theme.primary),
                const SizedBox(width: 6),

                _swatch(theme.secondary),
                const SizedBox(width: 6),

                _swatch(theme.outline),
              ],
            ),

            trailing: selected ? const Icon(Icons.check) : null,

            onTap: () {
              themeManager.setTheme(theme);
            },
          );
        },
      ),
    );
  }

  Widget _swatch(Color color) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}
