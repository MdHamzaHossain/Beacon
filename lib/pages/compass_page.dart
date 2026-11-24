import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/find_session.dart';
import '../schemas/location_point.dart';
import '../services/account_manager.dart';
import '../services/find_service.dart';
import '../services/tracking_manager.dart';
import '../utils/distance_trend.dart';
import '../utils/geo.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/page_body.dart';
import '../widgets/tracking_view.dart';
import 'radar_page.dart';

/// THE HERO FEATURE. Which way to walk, and how far.
///
///         N
///      ┌─────┐        dial  = rotates so N points real north
///    W │  ↗  │ E      arrow = points at your friend
///      └─────┘
///         S
///       127 m
///   ▼ Getting closer
///
/// Arrow angle = (bearing to friend) − (direction I'm facing)
class CompassPage extends StatefulWidget {
  final String sessionId;

  const CompassPage({super.key, required this.sessionId});

  @override
  State<CompassPage> createState() => _CompassPageState();
}

class _CompassPageState extends State<CompassPage> {
  final _trend = DistanceTrend();

  // Kept continuous so the animation never spins the long way round.
  double _arrowDegrees = 0;
  double _dialDegrees = 0;

  // Re-draws every few seconds so "location is 40s old" stays honest.
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 5),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _stopSharing(String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop sharing?'),
        content: Text(
          '$name will no longer see where you are, and you won\'t see them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep sharing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Stop'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await FindService.end(widget.sessionId);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me!.uid;

    return Scaffold(
      appBar: const BeaconAppBar(title: 'Compass'),
      body: TrackingView(
        sessionId: widget.sessionId,
        builder: (context, session, me, friend) =>
            _buildCompass(context, session, me, friend, myUid),
      ),
    );
  }

  Widget _buildCompass(
    BuildContext context,
    FindSession session,
    LocationPoint me,
    LocationPoint friend,
    String myUid,
  ) {
    final tracking = context.watch<TrackingManager>();
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final name = session.otherName(myUid);
    final distance = Geo.distance(me, friend);
    final bearing = Geo.bearing(me, friend);
    final trend = _trend.update(distance);

    _dialDegrees = nearestAngle(_dialDegrees, -tracking.heading);
    _arrowDegrees = nearestAngle(_arrowDegrees, bearing - tracking.heading);

    final updated = friend.updatedAt;
    final seconds = updated == null
        ? null
        : DateTime.now().difference(updated).inSeconds.clamp(0, 1 << 30);

    return PageBody(
      builder: (context, constraints) {
        // Fits portrait phones AND short landscape windows.
        final dialSize = min(
          constraints.maxWidth * 0.75,
          constraints.maxHeight * 0.55,
        ).clamp(160.0, 400.0);

        return Column(
          children: [
            Text(
              name,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${Geo.compassPoint(bearing)} · ${bearing.round()}°',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            // Up here, not below the fold: on a laptop this is the first
            // thing you need to know to read the dial.
            const SizedBox(height: 12),
            HeadingNote(tracking: tracking),
            const SizedBox(height: 20),

            SizedBox.square(
              dimension: dialSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedRotation(
                    turns: _dialDegrees / 360,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    child: CustomPaint(
                      size: Size.square(dialSize),
                      painter: _DialPainter(
                        ring: scheme.outline,
                        accent: scheme.primary,
                        north: scheme.error,
                        text: scheme.onSurface,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _arrowDegrees / 360,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    child: CustomPaint(
                      size: Size.square(dialSize * 0.62),
                      painter: _ArrowPainter(color: scheme.primary),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 16,
                ),
                child: Column(
                  children: [
                    Text('Distance', style: textTheme.labelLarge),
                    const SizedBox(height: 4),
                    Text(
                      Geo.formatDistance(distance),
                      style: textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '± ${(me.accuracy + friend.accuracy).round()} m accuracy',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
            TrendChip(trend: trend),

            if (seconds != null && seconds > 45) ...[
              const SizedBox(height: 8),
              Text(
                '$name\'s location is ${seconds}s old',
                style: TextStyle(color: scheme.error),
              ),
            ],

            const SizedBox(height: 24),

            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RadarPage(sessionId: widget.sessionId),
                    ),
                  ),
                  icon: const Icon(Icons.radar),
                  label: const Text('Radar View'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _stopSharing(name),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                  ),
                  icon: const Icon(Icons.location_off),
                  label: const Text('Stop Sharing'),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

/// The compass ring: ticks every 5°, bigger every 30°, and N / E / S / W.
class _DialPainter extends CustomPainter {
  final Color ring;
  final Color accent;
  final Color north;
  final Color text;

  _DialPainter({
    required this.ring,
    required this.accent,
    required this.north,
    required this.text,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;

    canvas.drawCircle(
      center,
      radius - 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(3, radius * 0.03)
        ..color = accent,
    );

    final tick = Paint()
      ..color = ring
      ..strokeCap = StrokeCap.round;

    for (var deg = 0; deg < 360; deg += 5) {
      final major = deg % 30 == 0;
      final angle = deg * pi / 180;
      final outer = radius * 0.92;
      final inner = radius * (major ? 0.80 : 0.86);

      tick.strokeWidth = major ? 2.5 : 1.2;

      canvas.drawLine(
        center + Offset(sin(angle) * inner, -cos(angle) * inner),
        center + Offset(sin(angle) * outer, -cos(angle) * outer),
        tick,
      );
    }

    const letters = {'N': 0, 'E': 90, 'S': 180, 'W': 270};
    letters.forEach((letter, deg) {
      final angle = deg * pi / 180;
      final at = center + Offset(sin(angle), -cos(angle)) * radius * 0.66;

      final painter = TextPainter(
        text: TextSpan(
          text: letter,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.13,
            color: letter == 'N' ? north : text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
    });
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.ring != ring ||
      old.accent != accent ||
      old.north != north ||
      old.text != text;
}

/// A beacon-style arrow pointing straight up (the rotation does the rest).
class _ArrowPainter extends CustomPainter {
  final Color color;

  _ArrowPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w * 0.82, h * 0.78)
      ..lineTo(w / 2, h * 0.62)
      ..lineTo(w * 0.18, h * 0.78)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color;
}
