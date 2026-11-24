import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../utils/app_config.dart';
import '../utils/log_category.dart';
import '../utils/logger.dart';

class GoogleDesktopAuthException implements Exception {
  final String message;
  const GoogleDesktopAuthException(this.message);

  @override
  String toString() => message;
}

/// Google sign-in for Windows, where the google_sign_in plugin doesn't exist.
///
/// This is the standard "installed app" OAuth flow:
///
///   1. Start a tiny web server on 127.0.0.1 on a random port
///   2. Open the system browser at Google's sign-in page
///   3. Google redirects the browser back to our tiny server with a `code`
///   4. Swap the code for tokens (PKCE proves we started step 2)
///   5. Hand the Google id token to Firebase
class GoogleDesktopAuth {
  static bool get isConfigured => AppConfig.hasGoogleDesktop;

  static Future<AuthCredential> signIn() async {
    if (!isConfigured) {
      throw const GoogleDesktopAuthException(
        'Google sign-in isn\'t set up for desktop. Add the desktop OAuth client to config.json.',
      );
    }

    final verifier = _randomString(64);
    final challenge = base64UrlEncode(
      sha256.convert(ascii.encode(verifier)).bytes,
    ).replaceAll('=', '');
    final state = _randomString(24);

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final redirectUri = 'http://127.0.0.1:${server.port}';

    try {
      final authUrl = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': AppConfig.googleDesktopClientId,
        'redirect_uri': redirectUri,
        'response_type': 'code',
        'scope': 'openid email profile',
        'code_challenge': challenge,
        'code_challenge_method': 'S256',
        'state': state,
        'prompt': 'select_account',
      });

      Logger.info(LogCategory.auth, 'Opening browser for Google sign-in');

      if (!await launchUrl(authUrl, mode: LaunchMode.externalApplication)) {
        throw const GoogleDesktopAuthException('Could not open the browser.');
      }

      final code = await _waitForCode(server, state).timeout(
        const Duration(minutes: 3),
        onTimeout: () =>
            throw const GoogleDesktopAuthException('Google sign-in timed out.'),
      );

      final response = await http.post(
        Uri.https('oauth2.googleapis.com', '/token'),
        body: {
          'code': code,
          'client_id': AppConfig.googleDesktopClientId,
          'client_secret': AppConfig.googleDesktopClientSecret,
          'redirect_uri': redirectUri,
          'grant_type': 'authorization_code',
          'code_verifier': verifier,
        },
      );

      if (response.statusCode != 200) {
        Logger.error(
          LogCategory.auth,
          'Google token exchange failed: ${response.body}',
        );
        throw const GoogleDesktopAuthException('Google sign-in failed.');
      }

      final tokens = jsonDecode(response.body) as Map<String, dynamic>;

      return GoogleAuthProvider.credential(
        idToken: tokens['id_token'] as String?,
        accessToken: tokens['access_token'] as String?,
      );
    } finally {
      await server.close(force: true);
    }
  }

  static Future<String> _waitForCode(HttpServer server, String state) async {
    await for (final request in server) {
      final params = request.uri.queryParameters;

      // Browsers also ask for /favicon.ico - ignore anything without our state.
      if (params['state'] != state) {
        request.response.statusCode = 404;
        await request.response.close();
        continue;
      }

      final code = params['code'];
      final ok = code != null;

      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write(_page(ok));
      await request.response.close();

      if (!ok) {
        throw const GoogleDesktopAuthException('Sign-in was cancelled.');
      }
      return code;
    }

    throw const GoogleDesktopAuthException('Sign-in was cancelled.');
  }

  static String _page(bool ok) =>
      '''
<!doctype html><html><body style="font-family:sans-serif;text-align:center;padding:48px;background:#1a1b26;color:#c0cad5">
<h2>${ok ? 'Signed in to Beacon' : 'Sign-in cancelled'}</h2>
<p>You can close this tab and go back to the app.</p>
</body></html>''';

  static String _randomString(int length) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }
}
