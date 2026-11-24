import 'dart:async';
import 'dart:convert';

// FCM 17 deprecates token APIs in favour of a new installation-id "direct-send"
// model. Classic tokens still work and the Worker's FCM HTTP v1 `token`
// target is well documented, so we keep them for now (see docs/PUSH.md).
// ignore_for_file: deprecated_member_use

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../schemas/chat.dart';
import '../schemas/find_session.dart';
import '../utils/app_config.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';
import 'chat_service.dart';
import 'find_service.dart';
import 'user_service.dart';
import 'backend.dart';

/// Everything notification related, in two halves:
///
///   APP CLOSED / IN BACKGROUND  (Android, Web)
///   ─────────────────────────
///   sender app ──notify()──▶ Cloudflare Worker ──FCM──▶ receiver's phone/browser
///                              (holds the secret key)      (system shows it)
///
///   APP OPEN  (Android, Windows, Web)
///   ────────
///   Firestore listener sees a new message / request ──▶ local notification
///
/// Windows has no FCM at all, so it only gets the "app open" half -
/// which still works while Beacon is minimised.
class PushService {
  static final _local = FlutterLocalNotificationsPlugin();

  /// Set by ChatPage so we don't notify about the chat you're looking at.
  static String? activeChatId;

  /// When a notification is tapped, its data lands here.
  /// NavigatorPage listens and opens the right page.
  static final opened = ValueNotifier<Map<String, dynamic>?>(null);

  static StreamSubscription<List<Chat>>? _chatsSub;
  static StreamSubscription<List<FindSession>>? _sessionsSub;
  static StreamSubscription<String>? _tokenSub;
  static String? _token;

  static bool get _fcmSupported =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  // ---------------------------------------------------------------- setup

  /// Once, at app start.
  static Future<void> init() async {
    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          windows: WindowsInitializationSettings(
            appName: 'Beacon',
            appUserModelId: 'Beacon.Beacon.App',
            guid: '5c0f6a51-0c3d-4c55-9b0b-6f1d2a7e9b41',
          ),
          web: WebInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null) opened.value = jsonDecode(payload);
        },
      );
    } catch (e) {
      Logger.warning(LogCategory.notification, 'Local notifications off: $e');
    }

    if (!_fcmSupported) return;

    try {
      // Tapped a push while the app was in the background.
      FirebaseMessaging.onMessageOpenedApp.listen((m) => opened.value = m.data);

      // Tapped a push while the app was fully closed.
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) opened.value = initial.data;
    } catch (e) {
      Logger.warning(LogCategory.notification, 'FCM unavailable: $e');
    }
  }

  /// After sign-in: save this device's push token, start "app open" alerts.
  static Future<void> register(String uid) async {
    _listenForAlerts(uid);

    if (!_fcmSupported) return;

    try {
      final messaging = FirebaseMessaging.instance;

      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        Logger.warning(LogCategory.notification, 'Push permission denied');
        return;
      }

      _token = await messaging.getToken(
        vapidKey: kIsWeb && AppConfig.webPushVapidKey.isNotEmpty
            ? AppConfig.webPushVapidKey
            : null,
      );

      if (_token != null) {
        await UserService.addPushToken(_token!);
        Logger.info(LogCategory.notification, 'Push token registered');
      }

      _tokenSub = messaging.onTokenRefresh.listen((token) {
        _token = token;
        UserService.addPushToken(token);
      });
    } catch (e, stack) {
      Logger.error(
        LogCategory.notification,
        'Push registration failed',
        error: e,
        stackTrace: stack,
      );
    }
  }

  /// Before sign-out: stop alerts and forget this device's token,
  /// so the next person on this device doesn't get your pushes.
  static Future<void> unregister() async {
    await _chatsSub?.cancel();
    await _sessionsSub?.cancel();
    await _tokenSub?.cancel();
    _chatsSub = null;
    _sessionsSub = null;
    _tokenSub = null;

    final token = _token;
    _token = null;
    if (token == null) return;

    try {
      await UserService.removePushToken(token);
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      Logger.warning(LogCategory.notification, 'Could not remove token: $e');
    }
  }

  // ---------------------------------------------------------- sending

  /// Asks the Worker to push a notification to [toUid]'s devices.
  /// Never throws - a failed push must not break sending a message.
  static Future<void> notify({
    required String toUid,
    required String title,
    required String body,
    required Map<String, String> data,
  }) async {
    if (!AppConfig.hasPushRelay) return;

    try {
      final idToken = await Backend.auth.currentUser?.getIdToken();
      if (idToken == null) return;

      final response = await http.post(
        Uri.parse(AppConfig.pushRelayUrl),
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'to': toUid,
          'title': title,
          'body': body,
          'data': data,
        }),
      );

      if (response.statusCode != 200) {
        Logger.warning(
          LogCategory.notification,
          'Push relay answered ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      Logger.warning(LogCategory.notification, 'Push relay unreachable: $e');
    }
  }

  // ------------------------------------------------- "app open" alerts

  static void _listenForAlerts(String uid) {
    _chatsSub?.cancel();
    _sessionsSub?.cancel();

    // Remember what we've already seen so only *new* things notify.
    final lastSeen = <String, DateTime>{};
    var firstChats = true;

    _chatsSub = ChatService.chatsFor(uid).listen((chats) {
      for (final chat in chats) {
        final at = chat.lastMessageAt;
        if (at == null) continue;

        final previous = lastSeen[chat.id];
        lastSeen[chat.id] = at;

        final isNew = !firstChats && (previous == null || at.isAfter(previous));
        final fromOther = chat.lastSenderId != null && chat.lastSenderId != uid;

        if (isNew && fromOther && chat.id != activeChatId) {
          _show(
            title: chat.otherName(uid),
            body: chat.lastMessage,
            data: {'type': 'message', 'chatId': chat.id},
          );
        }
      }
      firstChats = false;
    });

    final seenRequests = <String>{};
    var firstSessions = true;

    _sessionsSub = FindService.openSessionsFor(uid).listen((sessions) {
      for (final s in sessions) {
        final incoming = s.targetId == uid && s.status == FindStatus.pending;

        if (incoming && seenRequests.add(s.id) && !firstSessions) {
          _show(
            title: '${s.otherName(uid)} wants to find you',
            body: 'Tap to accept or decline.',
            data: {'type': 'find', 'sessionId': s.id},
          );
        }
      }
      firstSessions = false;
    });
  }

  static int _nextId = 0;

  static Future<void> _show({
    required String title,
    required String body,
    required Map<String, String> data,
  }) async {
    try {
      await _local.show(
        id: _nextId++,
        title: title,
        body: body,
        payload: jsonEncode(data),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'beacon_alerts',
            'Messages & Find Me',
            importance: Importance.high,
            priority: Priority.high,
          ),
          windows: WindowsNotificationDetails(),
          web: WebNotificationDetails(),
        ),
      );

      Logger.debug(LogCategory.notification, 'Shown: $title');
    } catch (e) {
      Logger.warning(LogCategory.notification, 'Could not show alert: $e');
    }
  }
}
