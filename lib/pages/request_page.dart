import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';
import 'compass_page.dart';

class RequestPage extends StatelessWidget {
  final String username;

  const RequestPage({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BeaconAppBar(title: 'Find Request'),

      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),

                child: Column(
                  children: [
                    SizedBox(height: constraints.maxHeight * 0.1),

                    Icon(
                      Icons.my_location,
                      size: (constraints.maxWidth * 0.2).clamp(64.0, 120.0),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      '$username wants to find you',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Allow location sharing so both of you can view relative direction and distance.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 32),

                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CompassPage(username: username),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Accept'),
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close),
                      label: const Text('Decline'),
                    ),

                    const SizedBox(height: 24),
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
