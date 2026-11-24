# Beacon — How Theme Switching Works

## The 4 pieces

```text
 themes.dart            app_theme.dart          theme_manager.dart          material_theme.dart
 ┌──────────────┐       ┌──────────────┐        ┌──────────────────┐        ┌───────────────────┐
 │ Themes.nord  │  is   │  AppTheme    │ held   │ ThemeManager     │  fed   │ buildMaterialTheme│
 │ Themes.dracula──────▶│  name        │──by───▶│ (ChangeNotifier) │──to───▶│ AppTheme→ThemeData│
 │ ...          │  an   │  family      │        │  theme           │        └───────────────────┘
 │ Themes.all   │       │  7 colors    │        │  setTheme(t)     │
 └──────────────┘       └──────────────┘        └──────────────────┘
```

### AppTheme: the palette (7 colors)

| Field | Material role | Used for | Tokyo Night |
|-------|---------------|----------|-------------|
| `primary` | `primary` | Buttons, my bubbles, compass arrow + ring | `#7AA2F7` |
| `secondary` | `secondary` | Other person's bubbles, banners, friend on radar | `#BB9AF7` |
| `background` | `surface` | Page background (cards/inputs are mixed from it) | `#1A1B26` |
| `outline` | `outline` | Borders, compass ticks, radar rings | `#565F89` |
| `contrast` | `onSurface` | Text and icons | `#C0CAF5` |
| `success` | `tertiary` | "Getting closer", you on the radar | `#9ECE6A` |
| `error` | `error` | Errors, "getting further", N on the dial | `#F7768E` |

`family` (`light`/`dark`) sets Material brightness, which also picks the light or dark logo.

### Filling the gaps

Material 3 wants ~25 color roles; we define 7. `buildMaterialTheme` derives the rest:

```text
surfaceContainer…  = background mixed with 3–11% contrast   (cards, inputs, nav bar)
primaryContainer   = background mixed with 25% primary      (selected tab pill)
onPrimary          = background OR contrast, whichever is easier to read on primary
```

That last rule (`readableOn`) is why light text never lands on a light button
(Tokyo Night's text `#C0CAF5` on its blue `#7AA2F7` would be unreadable). A unit test checks every theme.

<img src="screenshots/11_theme_sheet.png" width="220"> <img src="screenshots/30_theme_catppuccin_latte.png" width="220"> <img src="screenshots/31_theme_gruvbox_dark.png" width="220">

## The switch, step by step

```text
 User taps 🎨 (any app bar)  or  Profile → Appearance
        │
        ▼
 ThemePicker: one preview card per theme, drawn in that theme's own colors
        │  tap "Dracula"
        ▼
 themeManager.setTheme(Themes.dracula)
        │  ├─ Logger.info(THEME, "Theme changed from Tokyo Night to Dracula")
        │  ├─ _theme = Dracula
        │  ├─ notifyListeners()   ◀── the trigger
        │  ├─ save to device      (shared_preferences: "theme_name")
        │  └─ save to profile     (Firestore users/{uid}.themeName)
        ▼
 main.dart: Consumer<ThemeManager> rebuilds MaterialApp(theme: buildMaterialTheme(Dracula))
        ▼
 Every Theme.of(context) in every page (including pushed pages) → new colors
 CustomPainters (compass dial, radar) get new colors → repaint
```

## Where the theme comes from at start-up

```text
 app start ──▶ ThemeManager.load()  ── device's saved theme (instant, no flash)
                    │
 sign in   ──▶ AccountManager gets profile ──▶ themeManager.applyFromProfile(themeName)
                                               (theme follows you from your phone to your laptop)
```

## How widgets should read colors

```dart
final scheme = Theme.of(context).colorScheme;
scheme.primary, scheme.secondary, scheme.tertiary /* success */, scheme.error,
scheme.surface, scheme.onSurface, scheme.outline
```

**Never** `Colors.green` / `Colors.red` / hex literals in pages. Painters receive colors as parameters.

## Adding a theme

1. Add a `static const` to `lib/theme/themes.dart`:
   ```dart
   static const tokyoNightStorm = AppTheme(
     name: 'Tokyo Night Storm',
     family: ThemeFamily.dark,
     primary: Color(0xFF7AA2F7),
     secondary: Color(0xFFBB9AF7),
     background: Color(0xFF24283B),
     outline: Color(0xFF565F89),
     contrast: Color(0xFFC0CAF5),
     success: Color(0xFF9ECE6A),
     error: Color(0xFFF7768E),
   );
   ```
2. Add it to `Themes.all`.
3. Run `flutter test`. It fails if the name is a duplicate or button text is unreadable.

**Names are saved** (on device and in profiles). Renaming a theme makes saved choices fall back to Tokyo Night.

## Current themes (23)

Tokyo Night · Dracula · Catppuccin Mocha · Catppuccin Latte · Kanagawa · Everforest · Rose Pine ·
Monokai · Gruvbox Dark · Gruvbox Light · Nord · Nord Light · Solarized Dark · Solarized Light ·
VS Code · Serika Dark · Carbon · Matrix · Synthwave · Miami · Retrocast · Watermelon · Discord
