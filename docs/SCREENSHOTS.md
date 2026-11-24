# Beacon — Screenshots

These are rendered from the **real pages** with demo data (not mockups). Regenerate after UI changes:

```powershell
flutter test test/screenshots_test.dart --dart-define=SCREENSHOTS=true
```

The script swaps Firebase for in-memory fakes (`lib/services/backend.dart`), so it needs no Firebase
project. It renders each page and writes PNGs to `docs/screenshots/`.

---

## 1. Getting in

<img src="screenshots/01_login.png" width="260" alt="Login">

Email + password or Google. The 🎨 button works before you even sign in.

## 2. Chats (messaging is primary)

<img src="screenshots/02_chats.png" width="260" alt="Chats list"> <img src="screenshots/03_chat.png" width="260" alt="Chat with Alice">

The chat list, newest first, with a badge on **Find** for incoming requests.
Inside a chat, the banner offers **Find Me**.

## 3. The Find Me journey

**Sender**: tap Find Me → wait. Your location isn't shared until they accept.

<img src="screenshots/05_waiting.png" width="260" alt="Waiting for Eli to accept">

**Receiver**: the banner and the request card both lead to the consent screen.

<img src="screenshots/04_chat_incoming_request.png" width="260" alt="Dana wants to find you"> <img src="screenshots/06_request.png" width="260" alt="Accept or decline">

**Accepted**: the chat shows the live session, one tap to the Compass.

<img src="screenshots/12_chat_sharing.png" width="260" alt="Sharing location with Charlie">

## 4. Compass ↔ Radar

<img src="screenshots/07_compass.png" width="260" alt="Compass"> <img src="screenshots/08_radar.png" width="260" alt="Radar">

**Compass** (hero): the arrow points at Charlie, the ring keeps N on real north, and distance and trend sit below.
**Radar** (secondary): you're the center dot, rings auto-scale (here 125 / 250 m), and up = the way you're facing.

## 5. The Find tab

<img src="screenshots/09_find_tab.png" width="260" alt="Find tab">

Every request in one place: wants to find you, sharing now, waiting for an answer.

## 6. Profile & themes

<img src="screenshots/10_profile.png" width="260" alt="Profile"> <img src="screenshots/11_theme_sheet.png" width="260" alt="Theme sheet">

Each theme card is drawn in its own colors. Tap one to switch the whole app instantly.

<img src="screenshots/30_theme_catppuccin_latte.png" width="190" alt="Catppuccin Latte"> <img src="screenshots/31_theme_gruvbox_dark.png" width="190" alt="Gruvbox Dark"> <img src="screenshots/32_theme_rose_pine.png" width="190" alt="Rose Pine"> <img src="screenshots/33_theme_serika_dark.png" width="190" alt="Serika Dark">

*The same chat in Catppuccin Latte, Gruvbox Dark, Rose Pine, Serika Dark.*

## 7. Desktop / laptop (Windows)

![Desktop split view](screenshots/20_desktop_split.png)

Wide windows get a navigation rail and the chat list beside the open chat.

![Laptop compass without magnetometer](screenshots/21_laptop_compass_no_magnetometer.png)

On a laptop with no compass sensor (like the ThinkPad T490s), the dial is north-up and the notice
explains it first.
