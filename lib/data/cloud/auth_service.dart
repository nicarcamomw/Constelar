import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_config.dart';

/// Who is signed in: enough to show them and to key their data.
class CloudUser {
  const CloudUser({
    required this.uid,
    this.name,
    this.email,
    this.photoUrl,
    this.createdAt,
  });
  final String uid;
  final String? name;
  final String? email;
  final String? photoUrl;

  /// When the account was made, as Firebase keeps it (null if unknown).
  final DateTime? createdAt;
}

/// Signing in with Google. The app works without it: the cloud only keeps a
/// copy of the library so it survives a new phone.
abstract interface class AuthService {
  /// False where there's no cloud (the web preview, tests).
  bool get available;

  Stream<CloudUser?> watchUser();

  /// Gets Google ready ahead of the tap, so its sheet opens at once.
  Future<void> warmUp();

  /// Null if the Controller backed out.
  Future<CloudUser?> signIn();

  Future<void> signOut();

  /// Asks Google again who this is, right before deleting the account
  /// (Firebase wants a fresh sign-in for it). False if they backed out.
  Future<bool> reauthenticate();

  /// Deletes the signed-in account itself, and signs out.
  Future<void> deleteUser();
}

/// What went wrong signing in, in a few words for the screen: Google's or
/// Firebase's own code ("network_error", "user-disabled"), so a failure can
/// be told apart from another without a cable to the phone.
String signInErrorDetail(Object e) => switch (e) {
  GoogleSignInException(:final code, :final description) =>
    description == null || description.isEmpty
        ? code.name
        : '${code.name}: $description',
  FirebaseAuthException(:final code) => code,
  StateError(:final message) => message,
  _ => e.runtimeType.toString(),
};

/// Google confirmed someone else than the signed-in Controller.
class WrongAccountException implements Exception {
  const WrongAccountException();
}

/// No cloud here.
class NoAuthService implements AuthService {
  const NoAuthService();
  @override
  bool get available => false;
  @override
  Stream<CloudUser?> watchUser() => Stream.value(null);
  @override
  Future<void> warmUp() async {}
  @override
  Future<CloudUser?> signIn() async => null;
  @override
  Future<void> signOut() async {}
  @override
  Future<bool> reauthenticate() async => false;
  @override
  Future<void> deleteUser() async {}
}

/// Google Sign-In, handed to Firebase Auth.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, GoogleSignIn? google})
    : _auth = auth ?? FirebaseAuth.instance,
      _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  Future<void>? _ready;

  /// Once; but a failure isn't kept, or every retry would fail with it.
  Future<void> _init() => _ready ??= _google
      .initialize(serverClientId: FirebaseConfig.googleServerClientId)
      .onError((Object e, StackTrace s) {
        _ready = null;
        Error.throwWithStackTrace(e, s);
      });

  @override
  Future<void> warmUp() async {
    try {
      await _init();
    } catch (_) {
      // Signing in tries again, and tells what's wrong.
    }
  }

  /// Google also answers "canceled" when it refuses the app itself (a build
  /// whose signature the project doesn't know). Its words give it away:
  /// taken for a change of mind, the button would just do nothing.
  static bool _refused(GoogleSignInException e) {
    final why = e.description?.toLowerCase() ?? '';
    return why.contains('reauth') || why.contains('developer console');
  }

  @override
  bool get available => true;

  static CloudUser? _of(User? u) => u == null
      ? null
      : CloudUser(
          uid: u.uid,
          name: u.displayName,
          email: u.email,
          photoUrl: u.photoURL,
          createdAt: u.metadata.creationTime,
        );

  @override
  Stream<CloudUser?> watchUser() => _auth.authStateChanges().map(_of);

  /// Google's credential for whoever picks an account; null if they
  /// backed out.
  Future<AuthCredential?> _googleCredential() async {
    await _init();
    final GoogleSignInAccount account;
    try {
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (!_refused(e) &&
          (e.code == GoogleSignInExceptionCode.canceled ||
              e.code == GoogleSignInExceptionCode.interrupted)) {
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
    return GoogleAuthProvider.credential(idToken: idToken);
  }

  @override
  Future<CloudUser?> signIn() async {
    final credential = await _googleCredential();
    if (credential == null) return null;
    final result = await _auth.signInWithCredential(credential);
    return _of(result.user);
  }

  @override
  Future<bool> reauthenticate() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final credential = await _googleCredential();
    if (credential == null) return false;
    try {
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      // Another Google account than the one signed in: nothing is deleted.
      if (e.code == 'user-mismatch') throw const WrongAccountException();
      rethrow;
    }
    return true;
  }

  @override
  Future<void> deleteUser() async {
    await _auth.currentUser?.delete();
    await signOut();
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
