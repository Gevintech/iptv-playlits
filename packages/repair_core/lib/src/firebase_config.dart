import 'package:firebase_core/firebase_core.dart';

/// Values from the google-services.json of the Firebase project. They are
/// identifiers, not passwords: firestore.rules is what protects the data.
abstract final class FirebaseConfig {
  static const apiKey = 'AIzaSyCyel_zUQaTJmDJfrDzDooQnIf6prXNUWg';
  static const projectId = 'repair-link-b43cc';
  static const messagingSenderId = '717896966656';
  static const storageBucket = 'repair-link-b43cc.firebasestorage.app';

  /// mobilesdk_app_id. Both apps can share one.
  static const appId = '1:717896966656:android:cd01c2aff63e8185e5aee5';

  /// Build with `--dart-define=DEMO=true` to try the app without Firebase.
  static const demo = bool.fromEnvironment('DEMO');

  static bool get isReady => !demo && apiKey.isNotEmpty;

  static const options = FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    storageBucket: storageBucket,
  );
}
