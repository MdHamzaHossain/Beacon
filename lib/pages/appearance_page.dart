import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';
import '../widgets/theme_picker.dart';

/// Full-page theme gallery (Profile → Appearance).
/// The 🎨 button in the app bar shows the same picker as a bottom sheet.
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: BeaconAppBar(title: 'Appearance'),
      body: ThemePicker(),
    );
  }
}
