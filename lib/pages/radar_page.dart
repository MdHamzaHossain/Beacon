import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/find_session.dart';
import '../schemas/location_point.dart';
import '../services/account_manager.dart';
import '../services/tracking_manager.dart';
import '../utils/distance_trend.dart';
import '../utils/geo.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/page_body.dart';
import '../widgets/tracking_view.dart';

/// SECONDARY VIEW. Where your friend is relative to you, as a dot.
///
///   ┌───────────────┐
///   │   ·  100 m ·  │   rings scale automatically to the distance
///   │  ·   ●     ✦  │   ● = you (center)   ✦ = friend
///   │   ·   50 m ·  │
///   └───────────────┘
///
/// With a compass/movement heading the radar is "heading-up"
/// (straight ahead = up); otherwise it's north-up.
class RadarPage extends StatefulWidget {
  final String sessionId;

  const RadarPage({super.key, required this.sessionId});

  @override
  State<RadarPage> createState() => _RadarPageState();
}

class _RadarPageState extends State<RadarPage>
    with SingleTickerProviderStateMixin {
  final _trend = DistanceTrend();

  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me!.uid;

    return Scaffold(
      appBar: const BeaconAppBar(title: 'Radar'),
      body: TrackingView(
        sessionId: widget.sessionId,
        builder: (context, session, me, friend) =>
            _buildRadar(context, session, me, friend, myUid),
      ),
    );
  }

  Widget _buildRadar(
    BuildContext context,
    FindSession session,
    LocationPoint me,
    LocationPoint friend,
    String myUid,
  ) {
    final tracking = context.watch<TrackingManager>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final name = session.otherName(myUid);
    final distance = Geo.distance(me, friend);
    final bearing = Geo.bearing(me, friend);
    final trend = _trend.update(distance);

    final headingUp = tracking.headingSource != HeadingSource.none;
    final rotation = headingUp ? tracking.heading : 0.0;

    return PageBody(
      builder: (context, constraints) {
        final radarSize = min(
          constraints.maxWidth * 0.85,
          constraints.maxHeight * 0.6,
        ).clamp(200.0, 450.0);

        return Column(
          children: [
            Text(
              name,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              headingUp ? 'Up = the way you\'re facing' : 'Up = north',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            HeadingNote(tracking: tracking),
            const SizedBox(height: 16),

            SizedBox.square(
              dimension: radarSize,
              child: AnimatedBuilder(
                animation: _sweep,
                builder: (context, _) => CustomPaint(
                  painter: _RadarPainter(
                    distance: distance,
                    bearing: bearing - rotation,
                    northAngle: -rotation,
                    friendAccuracy: friend.accuracy,
                    sweep: _sweep.value,
                    ring: scheme.outline,
                    sweepColor: scheme.primary,
                    me: scheme.tertiary,
                    friend: scheme.secondary,
                    north: scheme.error,
                    label: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
            Text(
              'Distance: ${Geo.formatDistance(distance)}',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TrendChip(trend: trend),
            const SizedBox(height: 24),

            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.navigation),
              label: const Text('Compass View'),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class _RadarPainter extends CustomPainter {
  /// Meters to the friend.
  final double distance;

  /// Degrees, already corrected for which way is "up" on screen.
  final double bearing;

  /// Where north is on screen, in degrees.
  final double northAngle;

  final double friendAccuracy;

  /// 0..1 position of the rotating sweep.
  final double sweep;

  final Color ring;
  final Color sweepColor;
  final Color me;
  final Color friend;
  final Color north;
  final Color label;

  _RadarPainter({
    required this.distance,
    required this.bearing,
    required this.northAngle,
    required this.friendAccuracy,
    required this.sweep,
    required this.ring,
    required this.sweepColor,
    required this.me,
    required this.friend,
    required this.north,
    required this.label,
  });

  /// The outer ring's distance: the first "nice" number that fits the friend.
  static double rangeFor(double distance) {
    const steps = [
      10.0, 25.0, 50.0, 100.0, 250.0, 500.0, //
      1000.0, 2500.0, 5000.0, 10000.0, 25000.0, 50000.0,
    ];
    for (final step in steps) {
      if (distance * 1.15 <= step) return step;
    }
    return steps.last;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 4;
    final range = rangeFor(distance);

    // Background disc + rotating sweep.
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = sweepColor.withValues(alpha: 0.05),
    );

    final sweepAngle = sweep * 2 * pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      sweepAngle - pi / 2 - 0.6,
      0.6,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: sweepAngle - pi / 2 - 0.6,
          endAngle: sweepAngle - pi / 2,
          colors: [
            sweepColor.withValues(alpha: 0),
            sweepColor.withValues(alpha: 0.35),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Rings with distance labels.
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = ring;

    for (var i = 1; i <= 4; i++) {
      final r = radius * i / 4;
      canvas.drawCircle(center, r, ringPaint);

      if (i.isEven) {
        _text(
          canvas,
          Geo.formatDistance(range * i / 4),
          // Along the bottom of each ring, where the friend dot is least likely.
          center + Offset(4, r - radius * 0.11),
          size: radius * 0.06,
          color: label,
          centered: false,
        );
      }
    }

    // Cross hairs.
    canvas.drawLine(
      center - Offset(radius, 0),
      center + Offset(radius, 0),
      ringPaint,
    );
    canvas.drawLine(
      center - Offset(0, radius),
      center + Offset(0, radius),
      ringPaint,
    );

    // North marker on the outer ring.
    final n = northAngle * pi / 180;
    _text(
      canvas,
      'N',
      center + Offset(sin(n), -cos(n)) * (radius - radius * 0.08),
      size: radius * 0.09,
      color: north,
    );

    // Me.
    canvas.drawCircle(center, radius * 0.045, Paint()..color = me);

    // Friend (pinned to the edge if they're beyond the biggest range).
    final b = bearing * pi / 180;
    final r = min(distance / range, 1.0) * radius;
    final at = center + Offset(sin(b), -cos(b)) * r;

    final halo = (friendAccuracy / range * radius).clamp(0.0, radius * 0.4);
    if (halo > 0) {
      canvas.drawCircle(
        at,
        halo,
        Paint()..color = friend.withValues(alpha: 0.18),
      );
    }

    canvas.drawCircle(at, radius * 0.055, Paint()..color = friend);
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    required double size,
    required Color color,
    bool centered = true,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: size.clamp(9.0, 22.0),
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      centered ? at - Offset(painter.width / 2, painter.height / 2) : at,
    );
  }

  @override
  bool shouldRepaint(_RadarPainter old) => true; // the sweep moves every frame
}
