import 'package:flutter/material.dart';

import 'request_page.dart';
import '../widgets/beacon_app_bar.dart';

class ChatPage extends StatelessWidget {
  final String username;

  const ChatPage({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BeaconAppBar(title: username),

      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
            child: Row(
              children: [
                const Icon(Icons.my_location),

                const SizedBox(width: 12),

                const Expanded(child: Text('Want to locate this user?')),

                FilledButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RequestPage(username: username),
                      ),
                    );
                  },
                  icon: const Icon(Icons.navigation),
                  label: const Text('Find Me'),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _MessageBubble(
                    text: "Hey, where are you?",
                    isMine: false,
                  ),
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerRight,
                  child: _MessageBubble(text: "Near Gate A", isMine: true),
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerLeft,
                  child: _MessageBubble(
                    text: "Can you send me a Find Me request?",
                    isMine: false,
                  ),
                ),
              ],
            ),
          ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  IconButton(onPressed: () {}, icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final String text;
  final bool isMine;

  const _MessageBubble({required this.text, required this.isMine});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: isMine
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.secondary.withOpacity(0.15),

        borderRadius: BorderRadius.circular(12),
      ),

      child: Text(text),
    );
  }
}
