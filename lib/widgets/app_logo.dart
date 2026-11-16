import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../theme/theme_family.dart';
import '../theme/theme_manager.dart';

class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeManager>().theme;

    final asset = theme.family == ThemeFamily.dark
        ? 'assets/logos/beacon_dark.svg'
        : 'assets/logos/beacon_light.svg';

    return SvgPicture.asset(asset, width: size, height: size);
  }
}
