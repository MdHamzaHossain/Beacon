// Background push for the web build of Beacon.
//
// The browser runs this file on its own (even with the Beacon tab closed)
// and shows the notification the Cloudflare Worker sends through FCM.
//
// Values = the `web` block of lib/firebase_options.dart (public, not secrets).
// Re-copy them if you ever re-run `flutterfire configure` for a new project.

importScripts("https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js");

firebase.initializeApp((
    apiKey: 'AIzaSyBki1TRLHyuryPEBIhANcaY1v3WJhYTwsY',
    appId: '1:701227454106:android:cc10d932ad0ed81cea9923',
    messagingSenderId: '701227454106',
    projectId: 'beacon-67ecc',
    storageBucket: 'beacon-67ecc.firebasestorage.app',
  ));

// Messages with a `notification` block are shown automatically.
firebase.messaging();
