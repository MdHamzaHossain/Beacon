import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/app_user.dart';
import '../services/account_manager.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/user_avatar.dart';

/// Search people by @username. Picking someone opens (or creates) your chat
/// and pops back with its id - the caller decides how to show it.
class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  final _query = TextEditingController();
  Timer? _debounce;

  List<AppUser> _results = [];
  bool _searching = false;
  bool _opening = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    // Wait until typing pauses, so we don't query Firestore on every key.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(value));
  }

  Future<void> _search(String value) async {
    if (value.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }

    setState(() => _searching = true);

    try {
      final results = await UserService.search(value);
      if (mounted && value == _query.text) setState(() => _results = results);
    } catch (e) {
      Logger.error(LogCategory.database, 'User search failed', error: e);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _start(AppUser other) async {
    setState(() => _opening = true);

    try {
      final me = context.read<AccountManager>().me!;
      final chat = await ChatService.open(me, other);
      if (mounted) Navigator.pop(context, chat.id);
    } catch (e) {
      Logger.error(LogCategory.chat, 'Could not open chat', error: e);
      if (mounted) {
        setState(() => _opening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start the chat.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final typed = _query.text.trim().isNotEmpty;

    return Scaffold(
      appBar: const BeaconAppBar(title: 'New chat'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _query,
              autofocus: true,
              onChanged: _onChanged,
              decoration: InputDecoration(
                hintText: 'Search by username',
                prefixIcon: const Icon(Icons.alternate_email),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          if (_opening) const LinearProgressIndicator(),
          Expanded(
            child: ListView(
              children: [
                if (typed && !_searching && _results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Nobody found.', textAlign: TextAlign.center),
                  ),
                if (!typed)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Type the start of a username.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final user in _results)
                  ListTile(
                    leading: UserAvatar(name: user.displayName),
                    title: Text(user.displayName),
                    subtitle: Text('@${user.username}'),
                    trailing: user.isDemo
                        ? const Chip(label: Text('Demo'))
                        : const Icon(Icons.chat_bubble_outline),
                    enabled: !_opening,
                    onTap: () => _start(user),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
