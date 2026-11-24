import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/account_manager.dart';
import '../services/auth_service.dart';
import '../widgets/page_body.dart';

/// Signed in, but the profile couldn't be loaded from Firestore.
/// Says why, instead of silently staying on the login page.
class ProfileErrorPage extends StatelessWidget {
  const ProfileErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AccountManager>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: PageBody(
          centerVertically: true,
          maxWidth: 520,
          builder: (context, constraints) => Column(
            children: [
              Icon(Icons.cloud_off, size: 72, color: scheme.error),
              const SizedBox(height: 16),
              Text(
                'Can\'t load your profile',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(
                    account.errorMessage ?? 'Unknown error',
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: account.retry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                  OutlinedButton(
                    onPressed: AuthService.signOut,
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
