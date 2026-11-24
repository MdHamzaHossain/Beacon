import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../widgets/app_logo.dart';
import '../widgets/page_body.dart';

/// Shown instead of the app when Firebase couldn't start:
/// either it hasn't been configured yet, or this platform isn't supported (Linux).
class SetupPage extends StatelessWidget {
  final String error;

  const SetupPage({super.key, required this.error});

  bool get _isLinux => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          centerVertically: true,
          maxWidth: 560,
          builder: (context, constraints) => Column(
            children: [
              const AppLogo(size: 88),
              const SizedBox(height: 16),
              Text(
                _isLinux
                    ? 'Linux isn\'t supported yet'
                    : 'Firebase isn\'t set up',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                _isLinux
                    ? 'Beacon runs on Firebase, which has no Linux support. '
                          'Use the Android, Windows or web version.'
                    : 'Run `flutterfire configure` in the project folder, then restart the app. '
                          'Full steps are in docs/SETUP.md.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(error, style: textTheme.bodySmall),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
