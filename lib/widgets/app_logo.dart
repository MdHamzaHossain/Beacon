import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Beacon lighthouse. Picks the light or dark artwork from the current
/// theme's brightness, so it swaps automatically when the theme changes.
class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final asset = isDark
        ? 'assets/logos/beacon_dark.svg'
        : 'assets/logos/beacon_light.svg';

    return SvgPicture.asset(asset, width: size, height: size);
  }
}
