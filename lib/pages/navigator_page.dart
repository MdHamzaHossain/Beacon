import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/find_session.dart';
import '../services/account_manager.dart';
import '../services/find_service.dart';
import '../services/push_service.dart';
import '../utils/constants.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';

import 'chat_page.dart';
import 'find_page.dart';
import 'home_page.dart';
import 'profile_page.dart';

/// The app shell. Swaps between the three tabs.
///
///   narrow / short window → bottom NavigationBar
///   wide window           → NavigationRail on the left
///
/// Also opens the right page when a notification is tapped.
class NavigatorPage extends StatefulWidget {
  const NavigatorPage({super.key});

  @override
  State<NavigatorPage> createState() => _NavigatorPageState();
}

class _NavigatorPageState extends State<NavigatorPage> {
  int currentIndex = 0;

  static const pageNames = ['Chats', 'Find', 'Profile'];

  late final Stream<List<FindSession>> _sessions;

  @override
  void initState() {
    super.initState();

    final uid = context.read<AccountManager>().me!.uid;
    _sessions = FindService.openSessionsFor(uid);

    PushService.opened.addListener(_onNotificationOpened);

    // A notification may have launched the app before this page existed.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _onNotificationOpened(),
    );
  }

  @override
  void dispose() {
    PushService.opened.removeListener(_onNotificationOpened);
    super.dispose();
  }

  Future<void> _onNotificationOpened() async {
    final data = PushService.opened.value;
    if (data == null || !mounted) return;
    PushService.opened.value = null;

    Logger.info(LogCategory.notification, 'Opened from notification: $data');

    final uid = context.read<AccountManager>().me!.uid;

    if (data['type'] == 'message' && data['chatId'] != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ChatPage(chatId: data['chatId'])),
      );
    } else if (data['type'] == 'find' && data['sessionId'] != null) {
      final session = await FindService.get(data['sessionId']);
      if (!mounted) return;

      if (session == null) return;
      openFindSession(context, session, uid);
    }
  }

  void _select(int index) {
    Logger.info(LogCategory.navigation, 'Opened ${pageNames[index]} page');
    setState(() => currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AccountManager>().me!.uid;

    // IndexedStack keeps each tab alive, so switching back keeps scroll position.
    final body = IndexedStack(
      index: currentIndex,
      children: const [HomePage(), FindPage(), ProfilePage()],
    );

    return StreamBuilder<List<FindSession>>(
      stream: _sessions,
      builder: (context, snapshot) {
        final incoming = (snapshot.data ?? [])
            .where((s) => s.targetId == uid && s.status == FindStatus.pending)
            .length;

        final findIcon = Badge(
          isLabelVisible: incoming > 0,
          label: Text('$incoming'),
          child: const Icon(Icons.explore_outlined),
        );

        final findSelectedIcon = Badge(
          isLabelVisible: incoming > 0,
          label: Text('$incoming'),
          child: const Icon(Icons.explore),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final useRail =
                constraints.maxWidth >= AppConstants.tabletBreakpoint &&
                constraints.maxHeight >= AppConstants.railMinHeight;

            if (useRail) {
              final extended =
                  constraints.maxWidth >= AppConstants.desktopBreakpoint;

              return Scaffold(
                body: Row(
                  children: [
                    SafeArea(
                      child: NavigationRail(
                        extended: extended,
                        labelType: extended
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        selectedIndex: currentIndex,
                        onDestinationSelected: _select,
                        destinations: [
                          const NavigationRailDestination(
                            icon: Icon(Icons.chat_bubble_outline),
                            selectedIcon: Icon(Icons.chat_bubble),
                            label: Text('Chats'),
                          ),
                          NavigationRailDestination(
                            icon: findIcon,
                            selectedIcon: findSelectedIcon,
                            label: const Text('Find'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.person_outline),
                            selectedIcon: Icon(Icons.person),
                            label: Text('Profile'),
                          ),
                        ],
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: body),
                  ],
                ),
              );
            }

            return Scaffold(
              body: body,
              bottomNavigationBar: NavigationBar(
                selectedIndex: currentIndex,
                onDestinationSelected: _select,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.chat_bubble_outline),
                    selectedIcon: Icon(Icons.chat_bubble),
                    label: 'Chats',
                  ),
                  NavigationDestination(
                    icon: findIcon,
                    selectedIcon: findSelectedIcon,
                    label: 'Find',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profile',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
