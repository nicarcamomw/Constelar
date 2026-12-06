import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_config.dart';

/// Who is signed in: enough to show them and to key their data.
class CloudUser {
  const CloudUser({required this.uid, this.name, this.email, this.photoUrl});
  final String uid;
  final String? name;
  final String? email;
  final String? photoUrl;
}

/// Signing in with Google. The app works without it: the cloud only keeps a
/// copy of the library so it survives a new phone.
abstract interface class AuthService {
  /// False where there's no cloud (the web preview, tests).
  bool get available;

  Stream<CloudUser?> watchUser();

  /// Null if the Controller backed out.
  Future<CloudUser?> signIn();

  Future<void> signOut();
}

/// No cloud here.
class NoAuthService implements AuthService {
  const NoAuthService();
  @override
  bool get available => false;
  @override
  Stream<CloudUser?> watchUser() => Stream.value(null);
  @override
  Future<CloudUser?> signIn() async => null;
  @override
  Future<void> signOut() async {}
}

/// Google Sign-In, handed to Firebase Auth.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, GoogleSignIn? google})
    : _auth = auth ?? FirebaseAuth.instance,
      _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  Future<void>? _ready;

  Future<void> _init() => _ready ??= _google.initialize(
    serverClientId: FirebaseConfig.googleServerClientId,
  );

  @override
  bool get available => true;

  static CloudUser? _of(User? u) => u == null
      ? null
      : CloudUser(
          uid: u.uid,
          name: u.displayName,
          email: u.email,
          photoUrl: u.photoURL,
        );

  @override
  Stream<CloudUser?> watchUser() => _auth.authStateChanges().map(_of);

  @override
  Future<CloudUser?> signIn() async {
    await _init();
    final GoogleSignInAccount account;
    try {
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      // Google said yes but sent no token (a misconfigured client id):
      // say so plainly instead of a cryptic Firebase error.
      throw StateError('Google sign-in returned no ID token');
    }
    final result = await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
    return _of(result.user);
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    try {
      await _init();
      await _google.signOut();
    } catch (_) {
      // Already out of Google; Firebase is what matters.
    }
  }
}
