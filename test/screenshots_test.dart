// Renders the real Beacon pages with demo data and saves PNGs into
// docs/screenshots/. No Firebase project needed: Firestore and Auth are
// swapped for in-memory fakes through services/backend.dart.
//
//   flutter test test/screenshots_test.dart --dart-define=SCREENSHOTS=true
//
// Skipped during a normal `flutter test`, so it never rewrites the docs by surprise.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beacon/pages/chat_page.dart';
import 'package:beacon/pages/compass_page.dart';
import 'package:beacon/pages/login_page.dart';
import 'package:beacon/pages/navigator_page.dart';
import 'package:beacon/pages/radar_page.dart';
import 'package:beacon/pages/request_page.dart';
import 'package:beacon/pages/waiting_page.dart';
import 'package:beacon/schemas/chat.dart';
import 'package:beacon/schemas/location_point.dart';
import 'package:beacon/services/account_manager.dart';
import 'package:beacon/services/backend.dart';
import 'package:beacon/services/tracking_manager.dart';
import 'package:beacon/theme/material_theme.dart';
import 'package:beacon/theme/theme_manager.dart';

const enabled = bool.fromEnvironment('SCREENSHOTS');

const phone = Size(390, 844);
const desktop = Size(1280, 800);

const me = 'me';

// Where "you" are standing for the compass shots (Trafalgar Square).
const here = LocationPoint(latitude: 51.5080, longitude: -0.1281, accuracy: 6);

/// Moves a point some meters north / east.
LocationPoint offset(LocationPoint p, double north, double east) {
  return LocationPoint(
    latitude: p.latitude + north / 111320,
    longitude: p.longitude + east / (111320 * cos(p.latitude * pi / 180)),
    accuracy: 8,
  );
}

/// A TrackingManager that never touches GPS hardware.
class FakeTracking extends TrackingManager {
  final double fakeHeading;
  final HeadingSource source;
  final bool noMag;

  FakeTracking({
    this.fakeHeading = 0,
    this.source = HeadingSource.magnetometer,
    this.noMag = false,
  }) {
    myLocation = here;
  }

  @override
  void setUser(String? uid) {}

  @override
  double get heading => fakeHeading;

  @override
  HeadingSource get headingSource => source;

  @override
  bool get noMagnetometer => noMag;
}

// ------------------------------------------------------------- demo data

/// Fresh mock sign-in. The mock only reports the user to its first listener,
/// so every screenshot gets its own.
void signInDemoUser() {
  Backend.auth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(uid: me, email: 'sam@example.com', displayName: 'Sam'),
  );
}

Future<void> seed() async {
  final db = FakeFirebaseFirestore();
  Backend.firestore = db;
  signInDemoUser();

  final now = DateTime.now();
  Timestamp ago(int minutes) =>
      Timestamp.fromDate(now.subtract(Duration(minutes: minutes)));

  Future<void> user(String uid, String username, String name) =>
      db.collection('users').doc(uid).set({
        'username': username,
        'usernameLower': username.toLowerCase(),
        'displayName': name,
      });

  await user(me, 'sam', 'Sam');

  // [friend uid, name, minutes since last message, lines (true = me)]
  final chats = <(String, String, int, List<(bool, String)>)>[
    (
      'alice',
      'Alice',
      2,
      [
        (false, 'Are you at the main stage yet?'),
        (true, 'Almost, the queue at security is huge'),
        (false, 'I\'m near Gate A, by the merch tent'),
        (true, 'Ok I\'ll send you a Find Me when I\'m in'),
        (false, 'Meet near Gate A'),
      ],
    ),
    (
      'charlie',
      'Charlie',
      4,
      [
        (true, 'Lost you after the encore'),
        (false, 'Sharing my location, follow the arrow'),
      ],
    ),
    (
      'dana',
      'Dana',
      6,
      [
        (false, 'Library or the cafe?'),
        (true, 'Cafe, 2nd floor'),
        (false, 'Can\'t see you, sending a Find Me'),
      ],
    ),
    (
      'bob',
      'Bob',
      15,
      [
        (false, 'Did you get the tickets?'),
        (true, 'Yep, both in my wallet app'),
        (false, 'Where are you?'),
      ],
    ),
    (
      'eli',
      'Eli',
      38,
      [
        (false, 'Convention hall B is packed'),
        (true, 'I\'m at the indie games booth'),
      ],
    ),
    (
      'farah',
      'Farah',
      70,
      [
        (true, 'Food court in 10?'),
        (false, 'Make it 15, the panel line is slow'),
      ],
    ),
    (
      'gus',
      'Gus',
      180,
      [(false, 'Did you arrive yet?'), (true, 'Parking now')],
    ),
    (
      'hana',
      'Hana',
      60 * 26,
      [
        (false, 'See you at the mall later?'),
        (true, 'Yes! 6pm at the fountain'),
      ],
    ),
  ];

  for (final (uid, name, minutes, lines) in chats) {
    await user(uid, uid, name);

    final chatId = Chat.idFor(me, uid);
    for (var i = 0; i < lines.length; i++) {
      final (mine, text) = lines[i];
      await db.collection('chats').doc(chatId).collection('messages').add({
        'senderId': mine ? me : uid,
        'text': text,
        'type': 'text',
        'createdAt': ago(minutes + lines.length - i),
      });
    }

    final (lastMine, lastText) = lines.last;
    await db.collection('chats').doc(chatId).set({
      'members': [me, uid],
      'memberNames': {me: 'Sam', uid: name},
      'lastMessage': lastText,
      'lastSenderId': lastMine ? me : uid,
      'lastMessageAt': ago(minutes),
    });
  }

  Future<void> session(
    String id,
    String friend,
    String name, {
    required bool iAsked,
    required String status,
    LocationPoint? friendAt,
  }) async {
    final requester = iAsked ? me : friend;
    final target = iAsked ? friend : me;
    final chatId = Chat.idFor(me, friend);

    await db.collection('findSessions').doc(id).set({
      'chatId': chatId,
      'requesterId': requester,
      'targetId': target,
      'members': [requester, target],
      'memberNames': {me: 'Sam', friend: name},
      'status': status,
      'locations': {
        if (friendAt != null)
          friend: {
            'lat': friendAt.latitude,
            'lng': friendAt.longitude,
            'accuracy': friendAt.accuracy,
            'updatedAt': Timestamp.now(),
          },
      },
      'createdAt': ago(3),
    });

    await db.collection('chats').doc(chatId).collection('messages').add({
      'senderId': requester,
      'text': 'Find Me request',
      'type': 'findRequest',
      'sessionId': id,
      'createdAt': ago(1),
    });
  }

  await session(
    'charlie_live',
    'charlie',
    'Charlie',
    iAsked: true,
    status: 'accepted',
    friendAt: offset(here, 95, 70), // ~118 m NE
  );
  await session('dana_asks', 'dana', 'Dana', iAsked: false, status: 'pending');
  await session('eli_waiting', 'eli', 'Eli', iAsked: true, status: 'pending');
}

// ------------------------------------------------------------- harness

Future<void> loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;

  for (final entry in manifest) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in entry['fonts'] as List) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }
}

final _boundary = GlobalKey();

Future<void> shot(
  WidgetTester tester,
  String name, {
  required Widget home,
  Size size = phone,
  double dpr = 2,
  String theme = 'Tokyo Night',
  TrackingManager? tracking,
  Future<void> Function(WidgetTester tester)? interact,
}) async {
  tester.view.physicalSize = size * dpr;
  tester.view.devicePixelRatio = dpr;

  SharedPreferences.setMockInitialValues({'theme_name': theme});

  late ThemeManager themeManager;
  late AccountManager account;

  signInDemoUser();

  await tester.runAsync(() async {
    themeManager = await ThemeManager.load();
    account = AccountManager(themeManager: themeManager);

    for (var i = 0; i < 100 && account.status != AccountStatus.ready; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  });

  expect(account.status, AccountStatus.ready, reason: 'demo account not ready');

  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: themeManager),
          ChangeNotifierProvider.value(value: account),
          ChangeNotifierProvider<TrackingManager>.value(
            value: tracking ?? FakeTracking(),
          ),
        ],
        child: Consumer<ThemeManager>(
          builder: (context, tm, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildMaterialTheme(tm.theme),
            home: home,
          ),
        ),
      ),
    ),
  );

  await settle(tester);

  if (interact != null) {
    await interact(tester);
    await settle(tester);
  }

  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundary),
  );

  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: dpr);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);

    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });

  // Unmount so timers / animations stop before the next shot.
  await tester.pumpWidget(const SizedBox());
  await settle(tester, rounds: 2);
  account.dispose();
}

// ------------------------------------------------------------- the shots

void main() {
  setUpAll(loadFonts);

  testWidgets('Generate docs screenshots', (tester) async {
    debugDisableShadows = false;
    addTearDown(tester.view.reset);

    await tester.runAsync(seed);

    final alice = Chat.idFor(me, 'alice');
    final charlie = Chat.idFor(me, 'charlie');
    final dana = Chat.idFor(me, 'dana');

    // --- phone -----------------------------------------------------------
    await shot(tester, '01_login', home: const LoginPage());
    await shot(tester, '02_chats', home: const NavigatorPage());
    await shot(tester, '03_chat', home: ChatPage(chatId: alice));
    await shot(
      tester,
      '04_chat_incoming_request',
      home: ChatPage(chatId: dana),
    );
    await shot(
      tester,
      '05_waiting',
      home: const WaitingPage(sessionId: 'eli_waiting'),
    );
    await shot(
      tester,
      '06_request',
      home: const RequestPage(sessionId: 'dana_asks'),
    );
    await shot(
      tester,
      '07_compass',
      home: const CompassPage(sessionId: 'charlie_live'),
      tracking: FakeTracking(fakeHeading: 15),
    );
    await shot(
      tester,
      '08_radar',
      home: const RadarPage(sessionId: 'charlie_live'),
      tracking: FakeTracking(fakeHeading: 15),
    );
    await shot(
      tester,
      '09_find_tab',
      home: const NavigatorPage(),
      interact: (t) => t.tap(find.text('Find').first),
    );
    await shot(
      tester,
      '10_profile',
      home: const NavigatorPage(),
      interact: (t) => t.tap(find.text('Profile').first),
    );
    await shot(
      tester,
      '11_theme_sheet',
      home: const NavigatorPage(),
      interact: (t) => t.tap(find.byIcon(Icons.palette_outlined).first),
    );
    await shot(tester, '12_chat_sharing', home: ChatPage(chatId: charlie));

    // --- desktop / laptop -------------------------------------------------
    await shot(
      tester,
      '20_desktop_split',
      size: desktop,
      dpr: 1.25,
      home: const NavigatorPage(),
      interact: (t) => t.tap(find.text('Alice').first),
    );
    await shot(
      tester,
      '21_laptop_compass_no_magnetometer',
      size: desktop,
      dpr: 1.25,
      home: const CompassPage(sessionId: 'charlie_live'),
      tracking: FakeTracking(source: HeadingSource.none, noMag: true),
    );

    // --- same chat in other themes ---------------------------------------
    for (final (file, theme) in [
      ('30_theme_catppuccin_latte', 'Catppuccin Latte'),
      ('31_theme_gruvbox_dark', 'Gruvbox Dark'),
      ('32_theme_rose_pine', 'Rose Pine'),
      ('33_theme_serika_dark', 'Serika Dark'),
    ]) {
      await shot(
        tester,
        file,
        theme: theme,
        home: ChatPage(chatId: alice),
      );
    }

    // Flutter checks this is back to normal before the test ends.
    debugDisableShadows = true;
  }, skip: !enabled);
}
