import 'package:flutter/material.dart';

/// A colored circle with someone's first letter.
///
/// The color is picked from the current theme using the name,
/// so the same person always gets the same color.
class UserAvatar extends StatelessWidget {
  final String name;
  final double radius;

  const UserAvatar({super.key, required this.name, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final options = [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      scheme.error,
    ];
    final color = options[name.hashCode.abs() % options.length];

    final letter = name.isEmpty
        ? '?'
        : String.fromCharCode(name.runes.first).toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.2),
      foregroundColor: color,
      child: Text(
        letter,
        style: TextStyle(fontWeight: FontWeight.w800, fontSize: radius * 0.9),
      ),
    );
  }
}
