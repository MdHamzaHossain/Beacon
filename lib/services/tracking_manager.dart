import 'dart:async';

import 'package:flutter/foundation.dart';

import '../schemas/find_session.dart';
import '../schemas/location_point.dart';
import '../utils/constants.dart';
import '../utils/geo.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import 'find_service.dart';
import 'location_service.dart';

/// Where the compass gets "which way am I facing" from.
enum HeadingSource {
  /// Real compass sensor (phones).
  magnetometer,

  /// No sensor, but you're walking - use the direction you're moving in.
  movement,

  /// No sensor and standing still - the dial is drawn north-up.
  none,
}

/// Shares my location with every *accepted* find session, and only those.
///
///   no accepted session  → GPS off, nothing shared
///   ≥1 accepted session  → GPS on, location written to each session (throttled)
///
/// It lives above MaterialApp (see main.dart) so the Compass and Radar pages
/// can both read [myLocation] and [heading] without starting their own GPS.
class TrackingManager extends ChangeNotifier {
  String? _uid;

  StreamSubscription<List<FindSession>>? _sessionsSub;
  StreamSubscription<LocationPoint>? _positionSub;
  StreamSubscription<double?>? _headingSub;

  List<FindSession> _accepted = [];
  bool _starting = false;

  // Writing to Firestore: at most one write per [locationMinInterval], but a
  // skipped write is DELAYED (not dropped), so the last position always lands.
  DateTime _lastWrite = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _pendingWrite;

  // GPS only reports after you move 3 m. While you stand still this re-sends
  // your position so your friend doesn't see it go stale.
  Timer? _heartbeat;

  /// Magnetic → true north correction for where you are (see Geo.declination).
  double _declination = 0;

  LocationPoint? myLocation;
  LocationProblem? problem;

  double? _deviceHeading;
  bool _sawMagnetometer = false;
  bool _compassGaveUp = false;
  Timer? _compassTimer;

  bool get isSharing => _positionSub != null;

  /// True when this device has no usable compass: either the platform has
  /// none (laptops, browsers) or no reading arrived within 5 seconds.
  bool get noMagnetometer =>
      !LocationService.platformHasCompass ||
      (_compassGaveUp && !_sawMagnetometer);

  HeadingSource get headingSource {
    if (_deviceHeading != null) return HeadingSource.magnetometer;
    if (myLocation?.course != null) return HeadingSource.movement;
    return HeadingSource.none;
  }

  /// Degrees from TRUE north the device is facing; 0 when unknown (north-up).
  ///
  /// The magnetometer measures from magnetic north, so the local declination
  /// is added. GPS course is already relative to true north.
  double get heading {
    final magnetic = _deviceHeading;
    if (magnetic != null) return (magnetic + _declination + 360) % 360;
    return myLocation?.course ?? 0;
  }

  /// Called by the provider whenever the signed-in user changes.
  void setUser(String? uid) {
    if (uid == _uid) return;

    _stopAll();
    _uid = uid;

    if (uid != null) {
      _sessionsSub = FindService.openSessionsFor(uid).listen(
        _onSessions,
        onError: (Object e) => Logger.error(
          LogCategory.tracking,
          'Session listener failed',
          error: e,
        ),
      );
    }
  }

  void _onSessions(List<FindSession> sessions) {
    final before = _accepted.map((s) => s.id).toSet();
    _accepted = sessions.where((s) => s.status == FindStatus.accepted).toList();

    // A session was just accepted while we already have a fix: send it now,
    // don't wait until we happen to move 3 m.
    final newlyAccepted = _accepted.any((s) => !before.contains(s.id));
    if (newlyAccepted && myLocation != null) _queueWrite();

    // Session snapshots arrive every time the friend moves. Only start once,
    // and after a permission problem wait for the user to press "Try again"
    // instead of asking for permission over and over.
    if (_accepted.isNotEmpty && !isSharing && !_starting && problem == null) {
      _startSharing();
    } else if (_accepted.isEmpty) {
      problem = null;
      _stopSharing();
    }
  }

  /// Try again after the user fixed permissions / turned location on.
  Future<void> retry() async {
    _stopSharing();
    problem = null;
    if (_accepted.isNotEmpty) await _startSharing();
  }

  Future<void> _startSharing() async {
    _starting = true;
    try {
      problem = await LocationService.ensurePermission();
    } finally {
      _starting = false;
    }
    notifyListeners();

    // Problem found, or every session ended while we were asking.
    if (problem != null || _accepted.isEmpty || isSharing) return;

    Logger.info(LogCategory.location, 'Location sharing started');

    _positionSub = LocationService.positions().listen(
      _onPosition,
      onError: (Object e) {
        Logger.error(LogCategory.location, 'Position stream failed', error: e);
      },
    );

    _heartbeat = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _queueWrite(),
    );

    _compassGaveUp = false;
    _compassTimer = Timer(const Duration(seconds: 5), () {
      _compassGaveUp = true;
      notifyListeners();
    });

    _headingSub = LocationService.headings().listen((value) {
      if (value == null) return;
      _sawMagnetometer = true;
      _deviceHeading = value;
      notifyListeners();
    });
  }

  void _onPosition(LocationPoint point) {
    myLocation = point;
    _declination = Geo.declination(point);
    notifyListeners();

    _queueWrite();
  }

  /// Writes now if allowed, otherwise once the interval has passed.
  void _queueWrite() {
    // Already scheduled - it reads myLocation when it fires, so it sends the newest fix.
    if (_pendingWrite != null) return;

    final wait =
        AppConstants.locationMinInterval -
        DateTime.now().difference(_lastWrite);

    if (wait <= Duration.zero) {
      _writeNow();
    } else {
      _pendingWrite = Timer(wait, () {
        _pendingWrite = null;
        _writeNow();
      });
    }
  }

  void _writeNow() {
    final uid = _uid;
    final point = myLocation;
    if (uid == null || point == null) return;

    _lastWrite = DateTime.now();

    for (final session in _accepted) {
      FindService.updateMyLocation(
        sessionId: session.id,
        uid: uid,
        point: point,
      ).catchError((Object e) {
        Logger.error(LogCategory.tracking, 'Location upload failed', error: e);
      });
    }
  }

  void _stopSharing() {
    if (!isSharing) return;

    _positionSub?.cancel();
    _headingSub?.cancel();
    _compassTimer?.cancel();
    _pendingWrite?.cancel();
    _heartbeat?.cancel();
    _pendingWrite = null;
    _heartbeat = null;
    _positionSub = null;
    _headingSub = null;
    _deviceHeading = null;

    Logger.info(LogCategory.location, 'Location sharing stopped');
    notifyListeners();
  }

  void _stopAll() {
    _sessionsSub?.cancel();
    _sessionsSub = null;
    _accepted = [];
    myLocation = null;
    _stopSharing();
  }

  @override
  void dispose() {
    _stopAll();
    super.dispose();
  }
}
