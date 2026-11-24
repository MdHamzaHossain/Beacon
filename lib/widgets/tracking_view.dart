import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/find_session.dart';
import '../schemas/location_point.dart';
import '../services/account_manager.dart';
import '../services/find_service.dart';
import '../services/location_service.dart';
import '../services/tracking_manager.dart';
import '../utils/distance_trend.dart';
import 'page_body.dart';

/// Shared by the Compass and Radar pages.
///
/// Listens to the session + my GPS and only calls [builder] once
/// everything needed to draw is there. Otherwise it shows why not:
///
///   session gone / stopped      → "Sharing stopped"
///   location permission problem → "Turn on location" + buttons
///   no GPS fix yet              → "Getting your location…"
///   no friend location yet      → "Waiting for Alice's location…"
class TrackingView extends StatefulWidget {
  final String sessionId;

  final Widget Function(
    BuildContext context,
    FindSession session,
    LocationPoint me,
    LocationPoint friend,
  )
  builder;

  const TrackingView({
    super.key,
    required this.sessionId,
    required this.builder,
  });

  @override
  State<TrackingView> createState() => _TrackingViewState();
}

class _TrackingViewState extends State<TrackingView> {
  // Created once. Creating it inside build() would re-subscribe to
  // Firestore every time the GPS ticks.
  late final Stream<FindSession?> _session = FindService.watch(
    widget.sessionId,
  );

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me?.uid ?? '';
    final tracking = context.watch<TrackingManager>();

    return StreamBuilder<FindSession?>(
      stream: _session,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final session = snapshot.data;

        if (session == null || session.status != FindStatus.accepted) {
          return _Message(
            icon: Icons.location_off_outlined,
            title: 'Sharing stopped',
            body: 'Location sharing for this request has ended.',
            action: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back'),
            ),
          );
        }

        final problem = tracking.problem;
        if (problem != null) {
          return _Message(
            icon: Icons.location_disabled,
            title: _problemTitle(problem),
            body: _problemBody(problem),
            action: Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () => LocationService.openSettings(problem),
                  icon: const Icon(Icons.settings),
                  label: const Text('Open settings'),
                ),
                OutlinedButton.icon(
                  onPressed: tracking.retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
            ),
          );
        }

        final me = tracking.myLocation;
        if (me == null) {
          return const _Message(
            icon: Icons.gps_not_fixed,
            title: 'Getting your location…',
            body: 'This can take a few seconds, especially indoors.',
            loading: true,
          );
        }

        final friend = session.locationOf(session.otherUid(myUid));
        if (friend == null) {
          return _Message(
            icon: Icons.person_pin_circle_outlined,
            title: 'Waiting for ${session.otherName(myUid)}…',
            body:
                'Their location will appear as soon as their device sends it.',
            loading: true,
          );
        }

        return widget.builder(context, session, me, friend);
      },
    );
  }

  static String _problemTitle(LocationProblem problem) {
    switch (problem) {
      case LocationProblem.serviceOff:
        return 'Location is turned off';
      case LocationProblem.denied:
      case LocationProblem.deniedForever:
        return 'Location permission needed';
    }
  }

  static String _problemBody(LocationProblem problem) {
    switch (problem) {
      case LocationProblem.serviceOff:
        return 'Turn on location services for this device '
            '(on Windows: Settings → Privacy & security → Location).';
      case LocationProblem.denied:
        return 'Beacon needs your location to show direction and distance.';
      case LocationProblem.deniedForever:
        return 'Location was blocked for Beacon. Allow it in the app settings.';
    }
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final bool loading;

  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PageBody(
      centerVertically: true,
      maxWidth: 480,
      builder: (context, constraints) => Column(
        children: [
          Icon(icon, size: 72, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center),
          if (loading) ...[
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
          if (action != null) ...[const SizedBox(height: 24), action!],
        ],
      ),
    );
  }
}

/// "Getting closer" / "Getting further" / "Holding steady".
class TrendChip extends StatelessWidget {
  final Trend trend;

  const TrendChip({super.key, required this.trend});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (icon, label, color) = switch (trend) {
      Trend.closer => (Icons.trending_down, 'Getting closer', scheme.tertiary),
      Trend.further => (Icons.trending_up, 'Getting further', scheme.error),
      Trend.steady => (Icons.trending_flat, 'Holding steady', scheme.outline),
    };

    return Chip(
      avatar: Icon(icon, color: color),
      label: Text(label),
      side: BorderSide(color: color),
    );
  }
}

/// Explains where "which way am I facing" comes from when it isn't a real compass.
class HeadingNote extends StatelessWidget {
  final TrackingManager tracking;

  const HeadingNote({super.key, required this.tracking});

  @override
  Widget build(BuildContext context) {
    final String? text = switch (tracking.headingSource) {
      HeadingSource.magnetometer => null,
      HeadingSource.movement =>
        !tracking.noMagnetometer
            ? 'Compass not ready - using your walking direction.'
            : 'Your device doesn\'t have a magnetometer. '
                  'Using your walking direction instead.',
      HeadingSource.none =>
        !tracking.noMagnetometer
            ? 'Calibrating compass… wave your phone in a figure 8.'
            : 'Your device doesn\'t have a magnetometer. '
                  'The dial is north-up: turn until you face N, '
                  'or start walking to use your direction of travel.',
    };

    if (text == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 20, color: scheme.secondary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// Keeps an angle continuous so animations take the short way round
/// (350° → 10° turns +20°, not -340°).
double nearestAngle(double previous, double target) {
  final delta = ((target - previous) % 360 + 540) % 360 - 180;
  return previous + delta;
}
