import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/find_session.dart';
import '../services/account_manager.dart';
import '../services/find_service.dart';
import '../utils/time_format.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/page_body.dart';
import '../widgets/user_avatar.dart';
import 'chat_page.dart';
import 'compass_page.dart';
import 'new_chat_page.dart';
import 'request_page.dart';
import 'waiting_page.dart';

/// Opens the right page for a session, from anywhere:
///
///   accepted                 → CompassPage
///   pending, I asked         → WaitingPage
///   pending, I'm being asked → RequestPage
///   anything else            → "no longer active"
void openFindSession(BuildContext context, FindSession session, String myUid) {
  Widget? page;

  if (session.status == FindStatus.accepted) {
    page = CompassPage(sessionId: session.id);
  } else if (session.status == FindStatus.pending) {
    page = session.requesterId == myUid
        ? WaitingPage(sessionId: session.id)
        : RequestPage(sessionId: session.id);
  }

  if (page == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This request is no longer active.')),
    );
    return;
  }

  final target = page;
  Navigator.push(context, MaterialPageRoute(builder: (_) => target));
}

/// The Find tab: every request and live session in one place.
class FindPage extends StatefulWidget {
  const FindPage({super.key});

  @override
  State<FindPage> createState() => _FindPageState();
}

class _FindPageState extends State<FindPage> {
  late final Stream<List<FindSession>> _sessions;

  @override
  void initState() {
    super.initState();
    _sessions = FindService.openSessionsFor(
      context.read<AccountManager>().me!.uid,
    );
  }

  Future<void> _startFinding() async {
    // Pick a person → open the chat, where the Find Me button lives.
    final chatId = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const NewChatPage()),
    );

    if (chatId == null || !mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatPage(chatId: chatId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me!.uid;

    return Scaffold(
      appBar: const BeaconAppBar(title: 'Find', showBack: false),
      body: StreamBuilder<List<FindSession>>(
        stream: _sessions,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Could not load.\n${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final sessions = snapshot.data!;

          final incoming = sessions
              .where(
                (s) => s.status == FindStatus.pending && s.targetId == myUid,
              )
              .toList();
          final active = sessions
              .where((s) => s.status == FindStatus.accepted)
              .toList();
          final outgoing = sessions
              .where(
                (s) => s.status == FindStatus.pending && s.requesterId == myUid,
              )
              .toList();

          if (sessions.isEmpty) return _Empty(onStart: _startFinding);

          return PageBody(
            builder: (context, constraints) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (incoming.isNotEmpty)
                  _Section(
                    title: 'Wants to find you',
                    sessions: incoming,
                    myUid: myUid,
                    icon: Icons.person_pin_circle,
                    action: 'Respond',
                  ),
                if (active.isNotEmpty)
                  _Section(
                    title: 'Sharing now',
                    sessions: active,
                    myUid: myUid,
                    icon: Icons.share_location,
                    action: 'Compass',
                  ),
                if (outgoing.isNotEmpty)
                  _Section(
                    title: 'Waiting for an answer',
                    sessions: outgoing,
                    myUid: myUid,
                    icon: Icons.hourglass_top,
                    action: 'Open',
                  ),
                const SizedBox(height: 16),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: _startFinding,
                    icon: const Icon(Icons.search),
                    label: const Text('Find someone else'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<FindSession> sessions;
  final String myUid;
  final IconData icon;
  final String action;

  const _Section({
    required this.title,
    required this.sessions,
    required this.myUid,
    required this.icon,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          for (final session in sessions)
            Card(
              child: ListTile(
                leading: UserAvatar(name: session.otherName(myUid)),
                title: Text(session.otherName(myUid)),
                subtitle: Text(timeAgo(session.createdAt)),
                trailing: Text(
                  action,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => openFindSession(context, session, myUid),
              ),
            ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final VoidCallback onStart;
  const _Empty({required this.onStart});

  @override
  Widget build(BuildContext context) {
    return PageBody(
      centerVertically: true,
      builder: (context, constraints) => Column(
        children: [
          Icon(
            Icons.radar,
            size: (constraints.maxWidth * 0.2).clamp(64.0, 128.0),
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'No Active Tracking Sessions',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Text(
            'Tracking requests and active sessions will appear here.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.search),
            label: const Text('Start Finding Someone'),
          ),
        ],
      ),
    );
  }
}
