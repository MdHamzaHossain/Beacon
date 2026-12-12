<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logos/beacon_dark.svg">
    <img src="assets/logos/beacon_light.svg" width="96" alt="Beacon logo">
  </picture>
</p>

<h1 align="center">Beacon</h1>

<p align="center">
  <b>Chat. Then find each other.</b><br>
  A cross-platform Flutter messenger with consent-based friend finding.<br>
  Android · Windows · Web
</p>

> *"I'm in a crowded place (concert, campus, convention) and I want to find my friend."*

Chat first. When you need to find each other, send a **Find Me** request. Once your friend accepts,
you both get a **Compass** (which way, how far) and a **Radar** (where they are relative to you).
There are no maps and no routes, only direction and distance.

<img src="docs/screenshots/02_chats.png" width="200"> <img src="docs/screenshots/03_chat.png" width="200"> <img src="docs/screenshots/07_compass.png" width="200"> <img src="docs/screenshots/08_radar.png" width="200">

More in **[docs/SCREENSHOTS.md](docs/SCREENSHOTS.md)**.

## Features

- Real-time 1:1 messaging (Firestore)
- @username search to start chats
- Find Me requests with accept / decline / cancel / stop sharing
- Compass view: arrow + distance + "getting closer"
- Radar view: auto-scaling rings
- Real GPS on Android, Windows and web; magnetometer on phones; north-up fallback on laptops
- Push notifications (free Cloudflare Worker relay) + in-app notifications
- 23 developer themes (Tokyo Night, Catppuccin, Gruvbox, Nord, Kanagawa, Rose Pine, Monokai, …), saved across devices
- Email/password + Google sign-in (Android, Web, Windows)
- Fully responsive: phone, tablet, desktop window, browser at 300% zoom

## Platforms

Android (primary) · Windows · Web. Linux builds but Firebase doesn't support it.

## Tech

Flutter · Material 3 · Provider · Firebase Auth / Firestore / Cloud Messaging · geolocator ·
flutter_compass · Cloudflare Workers

## Getting started

See **[docs/SETUP.md](docs/SETUP.md)**. Then:

```powershell
flutter run --dart-define-from-file=config.json
```

## Docs

| | |
|---|---|
| [DESIGN_PHILOSOPHY](docs/DESIGN_PHILOSOPHY.md) | The rules this codebase follows |
| [STRUCTURE](docs/STRUCTURE.md) | Folders, what goes where |
| [NAVIGATION_AND_FLOW](docs/NAVIGATION_AND_FLOW.md) | Start-up, tabs, the Find Me journey, compass math |
| [THEMING](docs/THEMING.md) | How theme switching works, adding a theme |
| [FIREBASE_DATA](docs/FIREBASE_DATA.md) | Firestore model + security rules |
| [PUSH](docs/PUSH.md) | Free push notifications |
| [SETUP](docs/SETUP.md) | Keys and accounts, step by step |
| [ROADMAP](docs/ROADMAP.md) | Decisions + status |
| [SCREENSHOTS](docs/SCREENSHOTS.md) | Every screen, phone + desktop + themes |
