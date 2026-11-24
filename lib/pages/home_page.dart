import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/chat.dart';
import '../services/account_manager.dart';
import '../services/chat_service.dart';
import '../utils/constants.dart';
import '../utils/time_format.dart';
import '../widgets/app_logo.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/user_avatar.dart';
import 'chat_page.dart';
import 'new_chat_page.dart';

/// The Chats tab.
///
///   narrow → list only; tapping a chat pushes ChatPage
///   wide   → list on the left, the open chat on the right
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Stream<List<Chat>> _chats;

  final _search = TextEditingController();
  String _filter = '';

  /// The chat shown in the right pane (wide layout only).
  String? _selectedChatId;

  @override
  void initState() {
    super.initState();
    _chats = ChatService.chatsFor(context.read<AccountManager>().me!.uid);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(String chatId, {required bool split}) {
    if (split) {
      setState(() => _selectedChatId = chatId);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatPage(chatId: chatId)),
      );
    }
  }

  Future<void> _newChat({required bool split}) async {
    final chatId = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const NewChatPage()),
    );

    if (chatId != null && mounted) _open(chatId, split: split);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final split = constraints.maxWidth >= AppConstants.splitViewMinWidth;

        final list = _ChatList(
          chats: _chats,
          search: _search,
          filter: _filter,
          selectedChatId: split ? _selectedChatId : null,
          onFilter: (value) => setState(() => _filter = value),
          onOpen: (id) => _open(id, split: split),
          onNewChat: () => _newChat(split: split),
        );

        final newChatButton = IconButton(
          icon: const Icon(Icons.edit_square),
          tooltip: 'New chat',
          onPressed: () => _newChat(split: split),
        );

        if (!split) {
          return Scaffold(
            appBar: BeaconAppBar(title: 'Beacon', showBack: false),
            body: list,
            floatingActionButton: FloatingActionButton(
              tooltip: 'New chat',
              onPressed: () => _newChat(split: false),
              child: const Icon(Icons.person_add_alt_1),
            ),
          );
        }

        final sidebarWidth = (constraints.maxWidth * 0.35).clamp(
          AppConstants.sidebarMinWidth,
          AppConstants.sidebarMaxWidth,
        );

        return Row(
          children: [
            SizedBox(
              width: sidebarWidth,
              child: Scaffold(
                appBar: BeaconAppBar(
                  title: 'Beacon',
                  showBack: false,
                  actions: [newChatButton],
                ),
                body: list,
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _selectedChatId == null
                  ? const _NoChatSelected()
                  : ChatPage(
                      key: ValueKey(_selectedChatId),
                      chatId: _selectedChatId!,
                      embedded: true,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ChatList extends StatelessWidget {
  final Stream<List<Chat>> chats;
  final TextEditingController search;
  final String filter;
  final String? selectedChatId;
  final ValueChanged<String> onFilter;
  final ValueChanged<String> onOpen;
  final VoidCallback onNewChat;

  const _ChatList({
    required this.chats,
    required this.search,
    required this.filter,
    required this.selectedChatId,
    required this.onFilter,
    required this.onOpen,
    required this.onNewChat,
  });

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me!.uid;

    return StreamBuilder<List<Chat>>(
      stream: chats,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load chats.\n${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final all = snapshot.data!;
        final query = filter.trim().toLowerCase();
        final shown = query.isEmpty
            ? all
            : all
                  .where(
                    (c) => c.otherName(myUid).toLowerCase().contains(query),
                  )
                  .toList();

        return ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: search,
                onChanged: onFilter,
                decoration: const InputDecoration(
                  hintText: 'Search chats...',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),

            if (all.isEmpty)
              _EmptyChats(onNewChat: onNewChat)
            else if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'No chats match "$filter".',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: onNewChat,
                      icon: const Icon(Icons.person_search),
                      label: const Text('Search all users'),
                    ),
                  ],
                ),
              ),

            for (final chat in shown)
              _ChatTile(
                chat: chat,
                myUid: myUid,
                selected: chat.id == selectedChatId,
                onTap: () => onOpen(chat.id),
              ),

            // Room so the last chat isn't hidden behind the FAB.
            const SizedBox(height: 88),
          ],
        );
      },
    );
  }
}

class _ChatTile extends StatelessWidget {
  final Chat chat;
  final String myUid;
  final bool selected;
  final VoidCallback onTap;

  const _ChatTile({
    required this.chat,
    required this.myUid,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = chat.otherName(myUid);
    final mine = chat.lastSenderId == myUid;
    final preview = chat.lastMessage.isEmpty
        ? 'Say hi 👋'
        : (mine ? 'You: ${chat.lastMessage}' : chat.lastMessage);

    return ListTile(
      selected: selected,
      selectedTileColor: Theme.of(context).colorScheme.primaryContainer
          .withValues(alpha: 0.5),
      leading: UserAvatar(name: name),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        timeAgo(chat.lastMessageAt),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      onTap: onTap,
    );
  }
}

class _EmptyChats extends StatelessWidget {
  final VoidCallback onNewChat;
  const _EmptyChats({required this.onNewChat});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(
            Icons.forum_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'No chats yet',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Search for a friend by their @username to start.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onNewChat,
            icon: const Icon(Icons.person_search),
            label: const Text('Find a friend'),
          ),
        ],
      ),
    );
  }
}

class _NoChatSelected extends StatelessWidget {
  const _NoChatSelected();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLogo(size: 96),
                    const SizedBox(height: 16),
                    Text(
                      'Select a chat',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
