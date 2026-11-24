import 'package:flutter/material.dart';

import 'app_logo.dart';
import 'theme_picker.dart';

/// The app bar on every page: logo + title + 🎨 quick theme switch.
class BeaconAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  /// Small text under the title (e.g. "@alice").
  final String? subtitle;

  /// Extra buttons, shown before the 🎨 button.
  final List<Widget> actions;

  /// False inside the desktop split view, where there's nothing to go back to.
  final bool showBack;

  const BeaconAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppBar(
      automaticallyImplyLeading: showBack,
      titleSpacing: showBack ? 0 : 16,
      title: Row(
        children: [
          const AppLogo(size: 32),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        ...actions,
        IconButton(
          icon: const Icon(Icons.palette_outlined),
          tooltip: 'Theme',
          onPressed: () => showThemeSheet(context),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
