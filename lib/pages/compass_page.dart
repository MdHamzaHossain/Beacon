import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';
import 'radar_page.dart';

class CompassPage extends StatelessWidget {
  final String username;

  const CompassPage({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BeaconAppBar(title: username),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compassSize = (constraints.maxWidth * 0.65).clamp(180.0, 400.0);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    Text(
                      username,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),

                    const SizedBox(height: 24),

                    Container(
                      width: compassSize,
                      height: compassSize,

                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 8,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),

                      child: Center(
                        child: Transform.rotate(
                          angle: 0.785398,
                          child: Icon(
                            Icons.navigation,
                            size: compassSize * 0.45,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: const [
                            Text("Distance"),
                            SizedBox(height: 8),
                            Text(
                              "127 m",
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Chip(
                      avatar: Icon(Icons.trending_up),
                      label: Text("Getting Closer"),
                    ),

                    const SizedBox(height: 24),

                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RadarPage(username: username),
                          ),
                        );
                      },
                      icon: const Icon(Icons.radar),
                      label: const Text("Radar View"),
                    ),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.location_off),
                      label: const Text("Stop Sharing"),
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
