# Beacon — Decisions & Roadmap

Decisions made at handover (2026-11-24).

## Decisions

| Topic | Decision | Why |
|-------|----------|-----|
| Backend | **Firebase only**, Supabase dropped | Firebase covers auth, realtime data and push. Demonstrating Firebase is a goal. |
| Cost | **100% free** (Spark plan) | No Cloud Functions. |
| Push | **Cloudflare Worker relay** (free tier) | Holds the FCM service-account key server-side. App calls it with a Firebase ID token. |
| Platforms | **Android + Windows + Web** | FlutterFire has no Linux support; Linux stays "future compatible". |
| Auth | Email+password **and** Google | Google on Windows via system-browser OAuth (loopback redirect), since `google_sign_in` has no Windows support. |
| Contacts | Search `@username` → chat opens | No friend-request system; consent happens per Find Me request. |
| Location | **Real everywhere** (geolocator) | Android GPS, Windows Location service (T490s), browser geolocation. |
| Heading | Magnetometer where available; otherwise **north-up + GPS movement heading** with a "your device doesn't have a magnetometer" notice | Laptops have no compass sensor. |
| Find Me (sender) | "Waiting for Alice to accept…" screen with **Cancel** | Sender and receiver need different screens. |
| Find Me (receiver) | Existing RequestPage: Accept / Decline | Consent-based. |
| Demo data | **Seeded Firestore users** (5–10 chats) | Looks full; real data. Live Find Me demo uses two real accounts. |
| Themes | Persist choice (local + profile), add dev themes, bundle Nunito | Themes are identity. |
| Git | None for now; merged into the user's repo later | |

## Status

```text
DONE   Themes: 23 themes, Nunito bundled, saved on device + profile, readable-contrast check
DONE   Flow: Login → Username → Chats → Chat → Find Me → Waiting / Request → Compass ↔ Radar
DONE   Responsive: rail vs bottom bar, chat split view, PageBody skeleton, tiny-window test
DONE   Real location: geolocator everywhere, magnetometer on phones, north-up + movement fallback
DONE   Firebase: Auth (email + Google on Android/Web/Windows), Firestore live sync, security rules
DONE   Push: client + Cloudflare Worker relay; in-app local notifications on all platforms
DONE   Demo data seed script
DONE   Tests: geo math, trend, themes, setup page (flutter test)

NEEDS YOU  Firebase project + `flutterfire configure`        docs/SETUP.md steps 2-4
NEEDS YOU  Google desktop OAuth client (Windows)             docs/SETUP.md step 5
NEEDS YOU  Cloudflare Worker deploy                          docs/PUSH.md
```

## Ideas for later

- Unread counters / read receipts
- Background location on Android (foreground service) so sharing survives the app closing
- Auto-expire sessions after N minutes
- Session history / "last seen" on the Find tab
- Message editing / deleting
