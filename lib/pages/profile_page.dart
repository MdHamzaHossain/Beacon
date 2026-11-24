import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/account_manager.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/page_body.dart';
import '../widgets/user_avatar.dart';
import 'appearance_page.dart';

/// The Profile tab: who you are, appearance, sign out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _editName(BuildContext context, String current) async {
    final controller = TextEditingController(text: current);

    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Display name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name != null && name.trim().isNotEmpty) {
      await UserService.updateDisplayName(name);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (ok != true || !context.mounted) return;

    // Close any pages on top first, so nothing is left showing the old account.
    Navigator.of(context).popUntil((route) => route.isFirst);
    await AuthService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AccountManager>().me;
    final email = AuthService.currentUser?.email;
    final themeName = context.watch<ThemeManager>().theme.name;
    final textTheme = Theme.of(context).textTheme;

    if (me == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: const BeaconAppBar(title: 'Profile', showBack: false),
      body: PageBody(
        maxWidth: 560,
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Center(child: UserAvatar(name: me.displayName, radius: 44)),
            const SizedBox(height: 12),
            Text(
              me.displayName,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '@${me.username}',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),

            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Display name'),
                    subtitle: Text(me.displayName),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => _editName(context, me.displayName),
                  ),
                  if (email != null)
                    ListTile(
                      leading: const Icon(Icons.alternate_email),
                      title: const Text('Email'),
                      subtitle: Text(email),
                    ),
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('Appearance'),
                    subtitle: Text(themeName),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AppearancePage()),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: Icon(
                  Icons.logout,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: const Text('Sign out'),
                onTap: () => _signOut(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
