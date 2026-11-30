// Firebase for Constelar, read from android/app/google-services.json (the
// project constelar-mw). None of this is secret: it ships inside every APK.
// Regenerate if the Firebase app changes.
import 'package:firebase_core/firebase_core.dart';

abstract final class FirebaseConfig {
  static const android = FirebaseOptions(
    apiKey: 'AIzaSyAfGIqAEyyhNp1fXKm6jCm65o_qQ-4SIS4',
    appId: '1:447280779291:android:0edaa191701cf7942ba8be',
    messagingSenderId: '447280779291',
    projectId: 'constelar-mw',
    storageBucket: 'constelar-mw.firebasestorage.app',
  );

  /// The web OAuth client: Google Sign-In on Android asks for an ID token
  /// for it, and Firebase Auth accepts that token.
  static const googleServerClientId =
      '447280779291-mf8tqhvfs51t5i5osbqajm7ju6vpqije.apps.googleusercontent.com';
}
