# Beacon — Design Philosophy

The short version of `prompt.md`, written as rules you can check code against.

```text
Simple > Clever
Practical > Academic
Understandable > Perfect
Buildable > Architecturally Pure
```

---

## 1. The product rules

```text
        Beacon = Messenger + Location Features
                 ^^^^^^^^^
                 primary
```

| Rule | What it means in code |
|------|-----------------------|
| **Chat first, finding second** | The app opens on Chats. Find features are reached *from* a chat. |
| **Compass is the hero** | A request goes to the **Compass**. The Radar is reached only from the Compass. |
| **Compass ≠ Radar** | Two separate pages, two separate jobs. Neither absorbs the other. |
| **Consent-based** | Nobody's location is shared until they press **Accept**. Sharing can always be stopped. |
| **Online only** | No Bluetooth, P2P, Wi-Fi Direct, NFC. Everything goes through Firebase. |
| **Not a map app** | Direction + distance only. No routes, no turn-by-turn, no map tiles. |

```text
   Compass View                     Radar View
   ┌──────────────┐                 ┌──────────────┐
   │      ↗       │                 │   ·  ·  ·    │
   │   (arrow)    │   ── button ──▶ │  ·  ●   ·  ✦ │
   │   127 m      │   ◀── back ──── │   ·  ·  ·    │
   │ Getting      │                 │  you   friend│
   │ closer       │                 └──────────────┘
   └──────────────┘                 Purpose: WHERE they are
   Purpose: WHICH WAY + HOW FAR     relative to you
```

---

## 2. The code rules

### No premature structure
> Don't create a folder until there are actually multiple things that belong in it.

Rejected (unless they earn their place): `repositories/`, `controllers/`, `datasources/`, `services/`, `models/`, feature-module decomposition.

Kept: `pages/`, `widgets/`, `schemas/`, `theme/`, `utils/`, and `services/`, which was added only once
Firebase brought six things that talk to the outside world (see [STRUCTURE.md](STRUCTURE.md#why-services-exists-now)).
Services are plain static methods, not repositories.

Ask of every new file/folder: **"Why do I need this?"**. If there's no answer today, don't add it.

### Beginner-first
> "If I just learned Flutter, would I understand this?"

- `StatelessWidget` / `StatefulWidget` + `Provider` (`ChangeNotifier`). Nothing fancier.
- `Navigator.push` with `MaterialPageRoute`. No router packages.
- Readable over terse.

### Build the whole experience first
```text
Flow → UI → Navigation → Experience → Backend
```
The whole journey was designed before the backend was wired in. Firebase now supplies real data.

---

## 3. Responsive rules — "works under stress"

The app must survive: phone portrait/landscape, tablet, desktop, **tiny resizable windows**, **browser at 300% zoom**, split-screen.

> "I don't want that [overflow] error ANYWHERE."

Prefer:
```dart
LayoutBuilder        // size decisions come from the space you actually have
SingleChildScrollView / ListView   // content can always scroll instead of overflowing
Expanded / Flexible  // share space instead of claiming it
Wrap                 // rows that can break onto a new line
```

Avoid hard sizes:
```dart
width: 350            // ✗
(constraints.maxWidth * 0.65).clamp(180.0, 400.0)   // ✓ proportional AND clamped
```

The standard page skeleton, packaged as `widgets/page_body.dart` (`PageBody`):

```text
Scaffold
 └─ LayoutBuilder                 ← know the real size
     └─ SingleChildScrollView     ← never overflow vertically
         └─ Center
             └─ ConstrainedBox(maxWidth: 700)   ← don't stretch on desktop
                 └─ Column(...)
```

---

## 4. Themes are identity, not decoration

- Themes are a **first-class feature**.
- Lean on developer / editor / terminal palettes: Tokyo Night, Dracula, Gruvbox, Nord, Solarized, Catppuccin, Kanagawa, Everforest, Monokai, Monkeytype-style themes.
- Avoid social/corporate app branding (Discord, Messenger, WhatsApp).
- Every widget reads colors from the theme. **No hard-coded `Colors.red`** etc.

See [THEMING.md](THEMING.md).

---

## 5. Logging is a system

Not `ERROR: something broke` but `[RADAR] ERROR: something broke`.

Every log line = **Level** × **Category**. See [STRUCTURE.md](STRUCTURE.md#logging).

---

## 6. How work gets delivered

- Concrete, file-oriented, implementation-first.
- **Complete files**, not "replace lines 40–52".
- Small steps, clear priorities, incremental complexity.
- Filter: *"Can I actually finish this as a university project?"*
