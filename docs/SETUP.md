# Beacon — Setup (everything stays on free tiers)

Do these once, in order. Steps 1–4 make the app work. 5–7 are optional extras.

```text
 1. Windows prep            Developer Mode (plugin builds need symlinks)
 2. Firebase project        Auth + Firestore, Spark (free) plan
 3. flutterfire configure   generates lib/firebase_options.dart
 4. Deploy security rules   firestore.rules
 ───────────────────────── app works: sign up, chat, Find Me, compass
 5. Google sign-in          Android SHA-1 / Windows desktop OAuth client
 6. Push notifications      Cloudflare Worker (docs/PUSH.md)
 7. Demo data               tools/seed
```

## 1. Windows prep

- **Developer Mode**: Settings → System → For developers → Developer Mode **On**
  (otherwise `flutter build windows` fails with *"Building with plugins requires symlink support"*).
- **Location for desktop apps** (the T490s): Settings → Privacy & security → Location →
  *Location services* **On** and *Let desktop apps access your location* **On**.

## 2. Firebase project

1. <https://console.firebase.google.com> → **Add project** → name it `beacon` (Analytics optional).
   Stay on the **Spark** plan.
2. **Build → Authentication → Get started → Sign-in method**:
   enable **Email/Password** and **Google**.
3. **Build → Firestore Database → Create database** → production mode → pick a region near you.

## 3. Connect the app

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,windows,web
```

Pick your project. This **overwrites `lib/firebase_options.dart`** (currently a placeholder) and adds
the Google Services plugin to the Android build. Then:

```powershell
copy config.example.json config.json   # already done once, fill later steps in here
flutter run --dart-define-from-file=config.json
```

**Web only:** copy the `web` values from `lib/firebase_options.dart` into
`web/firebase-messaging-sw.js` (the `REPLACE_ME` fields).

## 4. Deploy the security rules

```powershell
firebase use --add            # choose the project
firebase deploy --only firestore:rules
```

Without this, Firestore's default production rules block everything and every screen shows
*permission-denied*.

> Note: `flutterfire configure` may add a `flutter` section to `firebase.json`. That's fine, keep both.

## 5. Google sign-in

**Web**: works after step 2. Add your hosting domain under Authentication → Settings → Authorized domains
when you deploy somewhere other than `localhost`.

**Android**: Firebase needs your debug key's SHA-1:
```powershell
cd android; .\gradlew signingReport
```
Copy the `SHA1` of the `debug` variant → Firebase console → Project settings → your Android app →
**Add fingerprint**. Then run `flutterfire configure` again.

**Windows** (system-browser sign-in):
1. <https://console.cloud.google.com> → select the **same project** → APIs & Services → Credentials →
   **Create credentials → OAuth client ID → Application type: Desktop app**.
2. Put the client ID and secret into `config.json`:
   ```json
   "GOOGLE_DESKTOP_CLIENT_ID": "1234-abc.apps.googleusercontent.com",
   "GOOGLE_DESKTOP_CLIENT_SECRET": "GOCSPX-..."
   ```
3. Firebase console → Authentication → Sign-in method → Google → **Safelist client IDs from external
   projects** → add that desktop client ID.

Without these values, the Google button is simply hidden on Windows.

## 6. Push notifications

See [PUSH.md](PUSH.md). Without it, notifications still appear **while Beacon is running**
(including minimised on Windows); they just don't arrive when the app is closed.

## 7. Demo data

1. Sign up in the app and pick a username.
2. Firebase console → Project settings → Service accounts → **Generate new private key** →
   save as `tools/seed/service-account.json` (git-ignored, never commit it).
3. ```powershell
   cd tools/seed
   npm install
   node seed.js --email you@example.com
   # optional: live compass demo around a real spot (your lat,lng)
   node seed.js --email you@example.com --near 51.5074,-0.1278
   ```

You get 8 demo friends with conversations. With `--near`:
- **Charlie** has an active session, standing ~120 m north-east → open the Compass.
- **Dana** sent you a Find Me request from ~300 m south-west → Accept it to see the flow.

Demo friends don't reply or move. For a live two-way demo, sign in with a second account on
another device (phone + laptop).

## Run targets

```powershell
flutter run -d windows  --dart-define-from-file=config.json
flutter run -d chrome   --dart-define-from-file=config.json
flutter run -d <phone>  --dart-define-from-file=config.json
```

VS Code: add `"args": ["--dart-define-from-file=config.json"]` to your launch configuration.

## Linux

FlutterFire doesn't support Linux, so the Linux build starts on a *"Linux isn't supported yet"* screen
instead of crashing.

## Before publishing anywhere

The Android application id is still `com.example.beacon`. The Play Store rejects `com.example.*`.
Change it **before** `flutterfire configure` if you plan to publish, because Firebase registers the id.
