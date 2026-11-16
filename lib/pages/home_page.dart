import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';
import 'chat_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 800;

        return isDesktop ? const _DesktopHome() : const _MobileHome();
      },
    );
  }
}

class _MobileHome extends StatelessWidget {
  const _MobileHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BeaconAppBar(title: "Beacon"),

      body: Column(
        children: [
          const _SearchBar(),

          Expanded(
            child: ListView(
              children: const [
                ChatTile(
                  username: "Alice",
                  message: "Meet near Gate A",
                  time: "2m",
                ),
                ChatTile(
                  username: "Bob",
                  message: "Where are you?",
                  time: "15m",
                ),
                ChatTile(
                  username: "Charlie",
                  message: "📍 Tracking Active",
                  time: "Now",
                ),
                ChatTile(
                  username: "David",
                  message: "Did you arrive yet?",
                  time: "1h",
                ),
              ],
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }
}

class _DesktopHome extends StatelessWidget {
  const _DesktopHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BeaconAppBar(title: "Beacon"),

      body: Row(
        children: [
          Container(
            width: 350,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),

            child: Column(
              children: [
                const _SearchBar(),

                Expanded(
                  child: ListView(
                    children: const [
                      ChatTile(
                        username: "Alice",
                        message: "Meet near Gate A",
                        time: "2m",
                      ),
                      ChatTile(
                        username: "Bob",
                        message: "Where are you?",
                        time: "15m",
                      ),
                      ChatTile(
                        username: "Charlie",
                        message: "📍 Tracking Active",
                        time: "Now",
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Center(
              child: Text(
                "Select a chat",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),

      child: TextField(
        decoration: InputDecoration(
          hintText: "Search users...",
          prefixIcon: const Icon(Icons.search),

          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}

class ChatTile extends StatelessWidget {
  final String username;
  final String message;
  final String time;

  const ChatTile({
    super.key,
    required this.username,
    required this.message,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(child: Text(username[0])),

      title: Text(username),

      subtitle: Text(message, overflow: TextOverflow.ellipsis),

      trailing: Text(time),

      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatPage(username: username)),
        );
      },
    );
  }
}
