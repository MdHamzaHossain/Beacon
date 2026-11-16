import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/theme_manager.dart';
import '../theme/themes.dart';
import 'app_logo.dart';

class BeaconAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const BeaconAppBar({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final themeManager = context.watch<ThemeManager>();

    return AppBar(
      title: Row(
        children: [const AppLogo(), const SizedBox(width: 12), Text(title)],
      ),

      actions: [
        IconButton(
          icon: const Icon(Icons.palette_outlined),
          tooltip: "Theme",

          onPressed: () {
            showModalBottomSheet(
              context: context,

              builder: (context) {
                return SafeArea(
                  child: ListView(
                    shrinkWrap: true,

                    children: Themes.all.map((theme) {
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

                          Navigator.pop(context);
                        },
                      );
                    }).toList(),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _swatch(Color color) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
