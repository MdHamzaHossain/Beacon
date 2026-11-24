import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/find_session.dart';
import '../services/account_manager.dart';
import '../services/find_service.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/page_body.dart';
import 'compass_page.dart';

/// The SENDER's screen after tapping "Find Me".
///
///   pending   → "Waiting for Alice to accept…" + Cancel
///   accepted  → replaced by the Compass automatically
///   declined  → "Alice declined" + Back
class WaitingPage extends StatefulWidget {
  final String sessionId;

  const WaitingPage({super.key, required this.sessionId});

  @override
  State<WaitingPage> createState() => _WaitingPageState();
}

class _WaitingPageState extends State<WaitingPage> {
  late final StreamSubscription<FindSession?> _sub;
  FindSession? _session;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _sub = FindService.watch(widget.sessionId).listen(_onSession);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  void _onSession(FindSession? session) {
    if (!mounted) return;

    // Accepted: swap this page for the Compass, so Back goes to the chat.
    if (session?.status == FindStatus.accepted) {
      _sub.cancel();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CompassPage(sessionId: widget.sessionId),
        ),
      );
      return;
    }

    setState(() {
      _session = session;
      _loaded = true;
    });
  }

  Future<void> _cancel() async {
    await FindService.cancel(widget.sessionId);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me!.uid;
    final session = _session;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    final name = session?.otherName(myUid) ?? '…';
    final status = session?.status;

    final pending = status == FindStatus.pending;

    return Scaffold(
      appBar: const BeaconAppBar(title: 'Find Request'),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : PageBody(
              centerVertically: true,
              maxWidth: 500,
              builder: (context, constraints) => Column(
                children: [
                  if (pending)
                    _Pulse(
                      size: (constraints.maxWidth * 0.3).clamp(96.0, 160.0),
                    )
                  else
                    Icon(
                      status == FindStatus.declined
                          ? Icons.do_not_disturb_on_outlined
                          : Icons.location_off_outlined,
                      size: 96,
                      color: scheme.error,
                    ),
                  const SizedBox(height: 24),
                  Text(
                    switch (status) {
                      FindStatus.pending => 'Waiting for $name to accept…',
                      FindStatus.declined => '$name declined',
                      _ => 'This request is no longer active',
                    },
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pending
                        ? 'Once $name accepts, you\'ll both see direction and distance to each other. '
                              'Your location is only shared after they accept.'
                        : 'You can send another request from the chat.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  if (pending)
                    OutlinedButton.icon(
                      onPressed: _cancel,
                      icon: const Icon(Icons.close),
                      label: const Text('Cancel request'),
                    )
                  else
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Back to chat'),
                    ),
                ],
              ),
            ),
    );
  }
}

/// A slowly pulsing beacon while we wait.
class _Pulse extends StatefulWidget {
  final double size;
  const _Pulse({required this.size});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;

          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: widget.size * (0.4 + 0.6 * t),
                height: widget.size * (0.4 + 0.6 * t),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.3 * (1 - t)),
                ),
              ),
              child!,
            ],
          );
        },
        child: Icon(Icons.my_location, size: widget.size * 0.35, color: color),
      ),
    );
  }
}
