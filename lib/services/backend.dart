import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// The Firebase objects every service uses, in one place.
///
/// In the app these are simply the real Firebase instances.
/// The screenshot script (test/screenshots_test.dart) swaps them for
/// in-memory fakes so pages can be rendered without a Firebase project.
class Backend {
  static FirebaseFirestore firestore = FirebaseFirestore.instance;
  static FirebaseAuth auth = FirebaseAuth.instance;
}
