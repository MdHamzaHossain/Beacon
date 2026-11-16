import 'package:flutter/material.dart';

import '../widgets/beacon_app_bar.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BeaconAppBar(title: 'Profile'),

      body: ListView(
        children: const [
          SizedBox(height: 24),

          CircleAvatar(radius: 40, child: Icon(Icons.person, size: 40)),

          SizedBox(height: 12),

          Center(
            child: Text(
              'Guest User',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
