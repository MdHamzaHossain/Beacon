/// Values that differ per developer / deployment.
///
/// They come from `config.json` at build time:
///
///   flutter run --dart-define-from-file=config.json
///
/// Copy `config.example.json` to `config.json` and fill it in.
/// `config.json` is git-ignored.
class AppConfig {
  /// Google OAuth "Desktop app" client, used for Google sign-in on Windows.
  static const googleDesktopClientId = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_ID',
  );

  /// Google says desktop client secrets are not really secret
  /// (they ship inside every desktop app), but we still keep it out of git.
  static const googleDesktopClientSecret = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_SECRET',
  );

  /// The Cloudflare Worker that sends push notifications.
  static const pushRelayUrl = String.fromEnvironment('PUSH_RELAY_URL');

  /// Web push key from Firebase console → Cloud Messaging → Web Push certificates.
  static const webPushVapidKey = String.fromEnvironment('WEB_PUSH_VAPID_KEY');

  static bool get hasGoogleDesktop =>
      googleDesktopClientId.isNotEmpty && googleDesktopClientSecret.isNotEmpty;

  static bool get hasPushRelay => pushRelayUrl.isNotEmpty;
}
