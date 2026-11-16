import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';
import 'chat_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BeaconAppBar(title: 'Beacon'),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search users...',
                prefixIcon: const Icon(Icons.search),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          Expanded(
            child: ListView(
              children: [
                _ChatTile(
                  username: "Alice",
                  message: "Meet near Gate A",
                  time: "2m",
                ),

                _ChatTile(
                  username: "Bob",
                  message: "Where are you?",
                  time: "15m",
                ),

                _ChatTile(
                  username: "Charlie",
                  message: "📍 Tracking Active",
                  time: "Now",
                ),

                _ChatTile(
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

class _ChatTile extends StatelessWidget {
  final String username;
  final String message;
  final String time;

  const _ChatTile({
    required this.username,
    required this.message,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(child: Text(username[0])),

      title: Text(username),

      subtitle: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis),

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
