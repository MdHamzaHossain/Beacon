import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/chat.dart';
import '../schemas/find_session.dart';
import '../schemas/message.dart';
import '../services/account_manager.dart';
import '../services/chat_service.dart';
import '../services/find_service.dart';
import '../services/push_service.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import '../utils/time_format.dart';
import '../widgets/beacon_app_bar.dart';
import 'find_page.dart';

/// One conversation.
///
///   ┌──────────────────────────────┐
///   │ app bar: name                │
///   │ Find banner (changes with    │ ← "Find Me" / "Waiting…" / "Respond" / "Compass"
///   │   the live request status)   │
///   │ messages (newest at bottom)  │
///   │ [ type a message…      ] ➤   │
///   └──────────────────────────────┘
class ChatPage extends StatefulWidget {
  final String chatId;

  /// True inside the desktop split view (no back button).
  final bool embedded;

  const ChatPage({super.key, required this.chatId, this.embedded = false});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final Stream<Chat?> _chat;
  late final Stream<List<Message>> _messages;
  late final Stream<List<FindSession>> _sessions;

  final _input = TextEditingController();
  final _inputFocus = FocusNode();

  bool _requesting = false;

  @override
  void initState() {
    super.initState();

    final uid = context.read<AccountManager>().me!.uid;

    _chat = ChatService.watch(widget.chatId);
    _messages = ChatService.messages(widget.chatId);
    _sessions = FindService.openSessionsFor(uid);

    PushService.activeChatId = widget.chatId;
  }

  @override
  void dispose() {
    if (PushService.activeChatId == widget.chatId) {
      PushService.activeChatId = null;
    }
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  Future<void> _send(Chat chat) async {
    final text = _input.text;
    if (text.trim().isEmpty) return;

    _input.clear();
    _inputFocus.requestFocus();

    try {
      await ChatService.sendText(
        chat: chat,
        me: context.read<AccountManager>().me!,
        text: text,
      );
    } catch (e) {
      Logger.error(LogCategory.chat, 'Send failed', error: e);
      if (!mounted) return;
      _input.text = text;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message not sent. Check your connection.'),
        ),
      );
    }
  }

  Future<void> _findMe(Chat chat) async {
    setState(() => _requesting = true);

    try {
      final sessionId = await FindService.request(
        chat: chat,
        me: context.read<AccountManager>().me!,
      );

      // request() may hand back an already-open session (e.g. they asked
      // you first), so let openFindSession pick the right page.
      final session = await FindService.get(sessionId);
      if (!mounted || session == null) return;

      openFindSession(context, session, context.read<AccountManager>().me!.uid);
    } catch (e) {
      Logger.error(LogCategory.tracking, 'Find Me request failed', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send the request.')),
        );
      }
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me!.uid;

    return StreamBuilder<Chat?>(
      stream: _chat,
      builder: (context, chatSnap) {
        final chat = chatSnap.data;

        if (chat == null) {
          return Scaffold(
            appBar: BeaconAppBar(title: 'Chat', showBack: !widget.embedded),
            body: Center(
              child: chatSnap.connectionState == ConnectionState.waiting
                  ? const CircularProgressIndicator()
                  : const Text('This chat doesn\'t exist.'),
            ),
          );
        }

        final otherName = chat.otherName(myUid);

        return Scaffold(
          appBar: BeaconAppBar(title: otherName, showBack: !widget.embedded),
          body: SafeArea(
            // In a very short window the banner and composer may each take at
            // most 30% of the height (and scroll), so messages always fit.
            child: LayoutBuilder(
              builder: (context, constraints) {
                Widget capped(Widget child) => ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * 0.3,
                  ),
                  child: SingleChildScrollView(child: child),
                );

                return Column(
                  children: [
                    capped(
                      StreamBuilder<List<FindSession>>(
                        stream: _sessions,
                        builder: (context, snap) {
                          final session = (snap.data ?? [])
                              .where((s) => s.chatId == chat.id)
                              .firstOrNull;

                          return _FindBanner(
                            session: session,
                            myUid: myUid,
                            otherName: otherName,
                            busy: _requesting,
                            onFindMe: () => _findMe(chat),
                          );
                        },
                      ),
                    ),

                    Expanded(
                      child: _MessageList(
                        messages: _messages,
                        myUid: myUid,
                        otherName: otherName,
                      ),
                    ),

                    capped(
                      _Composer(
                        controller: _input,
                        focusNode: _inputFocus,
                        onSend: () => _send(chat),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// The strip under the app bar. What it says depends on the live request.
class _FindBanner extends StatelessWidget {
  final FindSession? session;
  final String myUid;
  final String otherName;
  final bool busy;
  final VoidCallback onFindMe;

  const _FindBanner({
    required this.session,
    required this.myUid,
    required this.otherName,
    required this.busy,
    required this.onFindMe,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = session;

    IconData icon;
    String text;
    Widget button;

    if (s == null) {
      icon = Icons.my_location;
      text = 'Want to locate $otherName?';
      button = FilledButton.icon(
        onPressed: busy ? null : onFindMe,
        icon: const Icon(Icons.navigation),
        label: const Text('Find Me'),
      );
    } else if (s.status == FindStatus.accepted) {
      icon = Icons.share_location;
      text = 'Sharing location with $otherName';
      button = FilledButton.icon(
        onPressed: () => openFindSession(context, s, myUid),
        icon: const Icon(Icons.explore),
        label: const Text('Compass'),
      );
    } else if (s.requesterId == myUid) {
      icon = Icons.hourglass_top;
      text = 'Waiting for $otherName to accept…';
      button = OutlinedButton(
        onPressed: () => openFindSession(context, s, myUid),
        child: const Text('Open'),
      );
    } else {
      icon = Icons.person_pin_circle;
      text = '$otherName wants to find you';
      button = FilledButton(
        onPressed: () => openFindSession(context, s, myUid),
        child: const Text('Respond'),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: scheme.secondaryContainer.withValues(alpha: 0.6),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Icon(icon, color: scheme.secondary),
          Text(text),
          button,
        ],
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  final Stream<List<Message>> messages;
  final String myUid;
  final String otherName;

  const _MessageList({
    required this.messages,
    required this.myUid,
    required this.otherName,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Message>>(
      stream: messages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load messages.\n${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final list = snapshot.data!;

        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Say hi to $otherName 👋',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final maxBubble = constraints.maxWidth * 0.75;

            // reverse: true → index 0 (newest) sits at the bottom,
            // and the list starts scrolled to the newest message.
            return ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final message = list[index];
                final mine = message.senderId == myUid;

                final child = message.type == MessageType.findRequest
                    ? _FindRequestCard(
                        message: message,
                        mine: mine,
                        otherName: otherName,
                        myUid: myUid,
                      )
                    : _MessageBubble(message: message, mine: mine);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Align(
                    alignment: mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxBubble),
                      child: child,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final Message message;
  final bool mine;

  const _MessageBubble({required this.message, required this.mine});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final background = mine ? scheme.primary : scheme.secondaryContainer;
    final foreground = mine ? scheme.onPrimary : scheme.onSurface;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(14),
          topRight: const Radius.circular(14),
          bottomLeft: Radius.circular(mine ? 14 : 4),
          bottomRight: Radius.circular(mine ? 4 : 14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SelectableText(message.text, style: TextStyle(color: foreground)),
          const SizedBox(height: 2),
          Text(
            clockTime(message.createdAt),
            style: TextStyle(
              color: foreground.withValues(alpha: 0.7),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// A Find Me request inside the chat history, with its live status.
class _FindRequestCard extends StatefulWidget {
  final Message message;
  final bool mine;
  final String otherName;
  final String myUid;

  const _FindRequestCard({
    required this.message,
    required this.mine,
    required this.otherName,
    required this.myUid,
  });

  @override
  State<_FindRequestCard> createState() => _FindRequestCardState();
}

class _FindRequestCardState extends State<_FindRequestCard> {
  late final Stream<FindSession?> _session = FindService.watch(
    widget.message.sessionId ?? '_',
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<FindSession?>(
      stream: _session,
      builder: (context, snapshot) {
        final session = snapshot.data;
        final status = session?.status;

        final (label, color) = switch (status) {
          FindStatus.pending => ('Waiting for answer', scheme.secondary),
          FindStatus.accepted => ('Sharing now', scheme.tertiary),
          FindStatus.declined => ('Declined', scheme.error),
          FindStatus.cancelled => ('Cancelled', scheme.outline),
          FindStatus.ended => ('Ended', scheme.outline),
          null => ('…', scheme.outline),
        };

        return Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: session == null || !session.isOpen
                ? null
                : () => openFindSession(context, session, widget.myUid),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.navigation, color: scheme.primary),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.mine
                              ? 'You sent a Find Me request'
                              : '${widget.otherName} wants to find you',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(Icons.circle, size: 10, color: color),
                      Text(label),
                      Text(
                        clockTime(widget.message.createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Type a message...',
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton.filled(
            onPressed: onSend,
            tooltip: 'Send',
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
