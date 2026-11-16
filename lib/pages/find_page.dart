import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';

class FindPage extends StatelessWidget {
  const FindPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BeaconAppBar(title: 'Find'),

      body: const Center(child: Text('No Active Tracking Sessions')),
    );
  }
}
