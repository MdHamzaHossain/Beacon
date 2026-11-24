# Beacon — How Pages Switch & How the Flow Works

## 0. App start

```text
main()
 ├─ ThemeManager.load()          saved theme from this device (shared_preferences)
 ├─ Firebase.initializeApp()     fails? → SetupPage (not configured / Linux)
 ├─ PushService.init()           local notifications + "tapped a push" handlers
 └─ runApp(BeaconApp)

BeaconApp  (providers live ABOVE MaterialApp → every page, even pushed ones, can read them)
 ├─ ThemeManager
 ├─ AccountManager    ← listens to Firebase Auth + your profile doc
 ├─ TrackingManager   ← GPS on/off depending on accepted sessions
 └─ MaterialApp(home: AuthGate)

AuthGate picks the first screen from AccountManager.status:

   loading ──────▶ logo splash
   signedOut ────▶ LoginPage        email+password  /  Continue with Google
   needsProfile ─▶ UsernamePage     first sign-in only: pick @username
   ready ────────▶ NavigatorPage    the app
```

Signing in or out never calls `Navigator`: the status changes, `AuthGate` rebuilds, and the right page appears.

## 1. Tab switching (the shell)

`NavigatorPage` owns `currentIndex` and swaps the body. It does **not** push anything.
Tabs sit in an `IndexedStack`, so each keeps its scroll position.

```text
 narrow window / phone                       wide window (≥ 840 px and ≥ 360 px tall)
┌──────────────────────────────┐            ┌────┬─────────────────────────────────┐
│                              │            │ 💬 │                                 │
│     pages[currentIndex]      │            │ 🧭②│       pages[currentIndex]       │
│                              │            │ 👤 │                                 │
├─────────┬─────────┬──────────┤            │    │                                 │
│ 💬 Chats│ 🧭 Find②│ 👤 Profile│            └────┴─────────────────────────────────┘
└─────────┴─────────┴──────────┘             NavigationRail (labels shown ≥ 1200 px)
 NavigationBar                                ② = badge: incoming Find Me requests
```

## 2. Stack navigation (drilling in)

Inside a tab, pages are pushed on top (`Navigator.push`) and popped off (`Navigator.pop`).
`pushReplacement` swaps the top page, so Back skips it.

```text
 Stack grows upward ▲

 ┌─────────────┐
 │ RadarPage   │  pop → Compass
 ├─────────────┤
 │ CompassPage │  pop → Chat         (Waiting/Request was *replaced*, not stacked)
 ├─────────────┤
 │ ChatPage    │
 ├─────────────┤
 │NavigatorPage│  tabs
 └─────────────┘
```

## 3. The Find Me journey (two people, two screens)

```text
        SENDER (Alice)                    FIRESTORE                       RECEIVER (Bob)
        ──────────────                    ─────────                       ──────────────
 ChatPage                                                               ChatPage / Find tab / push
  [Find Me] ──request()──────────▶ findSessions/{id}                     banner: "Alice wants to find you"
     │                              status: pending ───────────────────▶ notification ─┐
     ▼ push                         + chat message card                                 ▼ push
 WaitingPage                                                            RequestPage
  "Waiting for Bob to accept…"                                           "Alice wants to find you"
  [Cancel] ──cancel()──▶ status: cancelled                               [Accept]   [Decline]
     │                                                                      │          │
     │                     status: accepted ◀────────accept()───────────────┘          └─▶ status: declined
     │ (listener sees it)                                                    │              (Alice's page:
     ▼ pushReplacement                                                      ▼ pushReplacement  "Bob declined")
 CompassPage ◀════════ locations.{alice} / locations.{bob} ════════▶ CompassPage
     │   ▲              (each phone writes ONLY its own,                    │   ▲
     │   │ pop           every ≥3 s / ≥3 m, only while accepted)            │   │
     ▼   │                                                                  ▼   │
 RadarPage                                                               RadarPage

 [Stop Sharing] on either side ──end()──▶ status: ended, locations wiped ──▶ both: "Sharing stopped"
```

What each step looks like:

| Sender taps Find Me | Receiver's chat | Receiver's consent | Both: Compass | Radar |
|---|---|---|---|---|
| <img src="screenshots/05_waiting.png" width="150"> | <img src="screenshots/04_chat_incoming_request.png" width="150"> | <img src="screenshots/06_request.png" width="150"> | <img src="screenshots/07_compass.png" width="150"> | <img src="screenshots/08_radar.png" width="150"> |

The order is intentional:

```text
✗  Request → Radar
✓  Request → Compass ↔ Radar      (Compass is the hero, Radar is secondary)
```

`openFindSession()` (in `find_page.dart`) is the one place that decides which page a session opens:

| Session status | You are… | Opens |
|---|---|---|
| `accepted` | either | CompassPage |
| `pending` | the requester | WaitingPage |
| `pending` | the target | RequestPage |
| anything else | — | "no longer active" snackbar |

It's used by the chat banner, the request card in the chat, the Find tab, and notification taps.

## 4. What the Compass actually computes

```text
                    my GPS ──┐
                             ├─▶ Geo.distance()  → "127 m"
   friend GPS (Firestore) ───┤
                             └─▶ Geo.bearing()   → 45° (NE)

   which way am I facing?   (TrackingManager.headingSource)
     phone magnetometer ─────────▶ magnetometer   (real compass)
     no sensor, walking ─────────▶ movement       (GPS direction of travel)
     no sensor, standing still ──▶ none           (dial drawn north-up + notice
                                                    "Your device doesn't have a magnetometer")

   arrow angle = bearing − heading
   dial angle  = − heading            (so the N on the ring points real north)
```

On a laptop (no magnetometer) the notice comes first, above the dial:

![Laptop compass](screenshots/21_laptop_compass_no_magnetometer.png)

`DistanceTrend` turns distance changes into **Getting closer / Getting further / Holding steady**, ignoring GPS jitter under 2 m.

## 5. Responsive layout switch (Chats tab)

```text
Chats tab width < 700                Chats tab width ≥ 700
┌──────────────────┐                 ┌──────────────┬──────────────────────────┐
│ Beacon        🎨 │                 │ Beacon  ✎ 🎨 │ Alice                 🎨 │
│ 🔍 Search chats  │                 │ 🔍 Search    │ [Find Me banner]         │
│ Alice  …    2m   │  tap → push     │ Alice ◀──────│ messages                 │
│ Bob    …   15m   │  ChatPage       │ Bob          │                          │
│              ➕  │                 │ Charlie      │ [ type… ]           ➤    │
└──────────────────┘                 └──────────────┴──────────────────────────┘
                                      sidebar = 35% of width, clamped 260–400 px
                                      tap → shows chat in the right pane
```

![Desktop split view](screenshots/20_desktop_split.png)

## 6. Notifications

```text
 App open (Android, Windows, Web)                 App closed (Android, Web)
 ────────────────────────────────                 ────────────────────────
 Firestore listener sees a new                    sender ─▶ Cloudflare Worker ─▶ FCM ─▶ system tray
 message / incoming request                                   (see PUSH.md)
   └─▶ local notification
       (skipped for the chat you're looking at)

 Tap ─▶ PushService.opened ─▶ NavigatorPage ─▶ ChatPage  or  openFindSession()
```
