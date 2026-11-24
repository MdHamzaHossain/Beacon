import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../schemas/find_session.dart';
import '../services/account_manager.dart';
import '../services/find_service.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import '../widgets/beacon_app_bar.dart';
import '../widgets/page_body.dart';
import 'compass_page.dart';

/// The RECEIVER's consent screen: "Alice wants to find you".
///
///   Accept  → replaced by the Compass (Back goes to where you came from)
///   Decline → closes
class RequestPage extends StatefulWidget {
  final String sessionId;

  const RequestPage({super.key, required this.sessionId});

  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  late final Stream<FindSession?> _session = FindService.watch(
    widget.sessionId,
  );

  bool _busy = false;

  Future<void> _accept(FindSession session) async {
    setState(() => _busy = true);

    try {
      await FindService.accept(session, context.read<AccountManager>().me!);
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => CompassPage(sessionId: session.id)),
      );
    } catch (e) {
      Logger.error(LogCategory.tracking, 'Accept failed', error: e);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decline(FindSession session) async {
    setState(() => _busy = true);

    try {
      await FindService.decline(session, context.read<AccountManager>().me!);
    } catch (e) {
      Logger.error(LogCategory.tracking, 'Decline failed', error: e);
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.watch<AccountManager>().me!.uid;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const BeaconAppBar(title: 'Find Request'),
      body: StreamBuilder<FindSession?>(
        stream: _session,
        builder: (context, snapshot) {
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final session = snapshot.data;
          final name = session?.otherName(myUid) ?? 'Someone';
          final pending = session?.status == FindStatus.pending;

          return PageBody(
            centerVertically: true,
            maxWidth: 500,
            builder: (context, constraints) => Column(
              children: [
                Icon(
                  pending ? Icons.my_location : Icons.location_off_outlined,
                  size: (constraints.maxWidth * 0.2).clamp(64.0, 120.0),
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  pending
                      ? '$name wants to find you'
                      : 'This request is no longer active',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  pending
                      ? 'Allow location sharing so both of you can view relative direction and distance. '
                            'You can stop sharing at any time.'
                      : '$name may have cancelled it.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                if (pending) ...[
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _accept(session!),
                    icon: const Icon(Icons.check),
                    label: const Text('Accept'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _decline(session!),
                    icon: const Icon(Icons.close),
                    label: const Text('Decline'),
                  ),
                ] else
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Back'),
                  ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}
