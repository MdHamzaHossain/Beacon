import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';

class RadarPage extends StatelessWidget {
  final String username;

  const RadarPage({super.key, required this.username});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BeaconAppBar(title: username),

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Container(
              width: 320,
              height: 320,

              decoration: BoxDecoration(
                shape: BoxShape.circle,

                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                ),
              ),

              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: Container(
                      width: 18,
                      height: 18,

                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),

                  Align(
                    alignment: const Alignment(0.55, -0.45),
                    child: Container(
                      width: 18,
                      height: 18,

                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text("Distance: 127 m"),

            const SizedBox(height: 12),

            const Chip(
              avatar: Icon(Icons.trending_up),
              label: Text("Getting Closer"),
            ),

            const SizedBox(height: 24),

            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.navigation),
              label: const Text("Compass View"),
            ),
          ],
        ),
      ),
    );
  }
}
