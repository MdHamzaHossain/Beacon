import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../theme/theme_manager.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import '../widgets/app_logo.dart';
import '../widgets/page_body.dart';

/// First sign-in only: pick the @username friends will search for.
class UsernamePage extends StatefulWidget {
  const UsernamePage({super.key});

  @override
  State<UsernamePage> createState() => _UsernamePageState();
}

class _UsernamePageState extends State<UsernamePage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _displayName = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    // Google accounts come with a name - use it as a starting point.
    final user = AuthService.currentUser;
    _displayName.text = user?.displayName ?? '';
  }

  @override
  void dispose() {
    _username.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await UserService.createProfile(
        username: _username.text,
        displayName: _displayName.text,
        themeName: context.read<ThemeManager>().theme.name,
      );
      // AccountManager sees the new profile and AuthGate moves on.
    } on UsernameTakenException {
      setState(() => _error = '@${_username.text.trim()} is already taken.');
    } catch (e) {
      Logger.error(LogCategory.auth, 'Profile creation failed', error: e);
      setState(() => _error = 'Could not create your profile. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: AuthService.signOut,
            child: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        child: PageBody(
          centerVertically: true,
          maxWidth: 420,
          builder: (context, constraints) => Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppLogo(size: 72)),
                const SizedBox(height: 16),
                Text(
                  'Pick a username',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Friends search for this to start a chat with you.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                TextFormField(
                  controller: _username,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixText: '@',
                  ),
                  validator: (v) => UserService.validateUsername(v ?? ''),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _displayName,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _create(),
                  decoration: const InputDecoration(
                    labelText: 'Display name (optional)',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _busy ? null : _create,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
