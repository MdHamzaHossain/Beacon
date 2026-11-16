import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';

class FindPage extends StatelessWidget {
  const FindPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BeaconAppBar(title: 'Find'),

      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),

                child: Column(
                  children: [
                    const SizedBox(height: 24),

                    Icon(
                      Icons.radar,
                      size: (constraints.maxWidth * 0.2).clamp(64.0, 128.0),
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
                      onPressed: () {},
                      icon: const Icon(Icons.search),
                      label: const Text('Start Finding Someone'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
