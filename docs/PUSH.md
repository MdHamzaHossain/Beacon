# Beacon — Free Push Notifications

## Why a Cloudflare Worker?

Sending a push through Firebase Cloud Messaging needs a **service-account key**: a secret that can send
pushes to *any* Beacon user. Shipping it in the app means anyone can extract it.
The usual home for it is Cloud Functions, but that needs the paid Blaze plan.

A Cloudflare Worker is free (100k requests/day, no card), so the key lives there.

```text
 ┌──────────────┐  1. POST /  {to, title, body, data}          ┌──────────────────────┐
 │ Alice's app  │     Authorization: Bearer <Firebase ID token>│  Cloudflare Worker   │
 │ sends "hi"   │─────────────────────────────────────────────▶│  beacon-push-relay   │
 └──────────────┘                                              │                      │
                       2. is this token a real user? ◀────────▶│ Google Identity API  │
                       3. do Alice & Bob share a chat? ◀──────▶│ Firestore REST       │
                       4. Bob's device tokens       ◀─────────▶│ pushTokens/{bob}     │
                                                               │                      │
 ┌──────────────┐  5. FCM HTTP v1 send (service-account key)   │  SECRET lives here   │
 │ Bob's phone  │◀─────────────────────────────────────────────│  only                │
 │ 🔔 Alice: hi │                                              └──────────────────────┘
 └──────────────┘
```

Check 3 means a user can only push to people they already have a chat with.

## What gets pushed

| Event | Title | Tap opens |
|-------|-------|-----------|
| New message | sender's name | that chat |
| Find Me request | "Alice wants to find you" | RequestPage |
| Request accepted | "Bob accepted" | Compass |
| Request declined | "Bob declined your Find Me request" | — |

## Platforms

| | App closed / background | App open |
|---|---|---|
| Android | ✅ FCM via Worker | ✅ local notification from Firestore listener |
| Web | ✅ FCM via Worker + `web/firebase-messaging-sw.js` | ✅ local notification |
| Windows | ❌ FCM doesn't exist on Windows | ✅ local notification (also when minimised) |

## Deploy (≈10 minutes)

1. **Service account key**: Firebase console → Project settings → Service accounts →
   *Generate new private key* → you get a JSON file. Keep it private.
2. **Cloudflare**: free account at <https://dash.cloudflare.com>.
3. ```powershell
   cd cloudflare/push-relay
   npx wrangler login
   ```
4. Edit `wrangler.toml`: set `FIREBASE_PROJECT_ID` and `FIREBASE_API_KEY`
   (both from Firebase console → Project settings → General; the API key is public).
5. Store the key as a secret (paste the whole JSON file contents when asked):
   ```powershell
   npx wrangler secret put SERVICE_ACCOUNT_JSON
   ```
6. ```powershell
   npx wrangler deploy
   ```
   It prints a URL like `https://beacon-push-relay.<you>.workers.dev`.
7. Put that URL into `config.json` → `"PUSH_RELAY_URL"`.
8. **Web only**: Firebase console → Project settings → Cloud Messaging → *Web Push certificates* →
   Generate → copy the key into `config.json` → `"WEB_PUSH_VAPID_KEY"`.

## Testing

- Sign in on the phone, background the app, send it a message from the laptop.
- Worker logs: `npx wrangler tail`.
- Beacon logs every relay answer under the `NOTIFICATION` category.

## Known limits

- `firebase_messaging` 17 marks `getToken()`/`onTokenRefresh` as deprecated in favour of a new
  installation-ID "direct-send" API. Classic tokens still work and the HTTP v1 `token` target is stable,
  so Beacon keeps them (see the comment at the top of `push_service.dart`).
- Expired tokens aren't pruned from `pushTokens/{uid}` automatically; FCM just rejects them (logged by the Worker).
