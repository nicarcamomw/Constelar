import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/auth_service.dart';
import '../../data/cloud/cloud_store.dart';
import '../../data/cloud/cloud_sync.dart';
import 'boveda_providers.dart';
import 'library_providers.dart';
import 'seron_providers.dart';
import 'sky_providers.dart';

/// Set by main once Firebase is up (the Android app). Off on the web preview
/// and in tests: there, the cloud simply isn't there.
var firebaseReady = false;

final authServiceProvider = Provider<AuthService>(
  (ref) => firebaseReady ? FirebaseAuthService() : const NoAuthService(),
);

final cloudStoreProvider = Provider<CloudStore>(
  (ref) => firebaseReady ? FirestoreCloudStore() : MemoryCloudStore(),
);

final cloudUserProvider = StreamProvider<CloudUser?>(
  (ref) => ref.watch(authServiceProvider).watchUser(),
);

enum SyncPhase { unavailable, signedOut, syncing, synced, failed }

class SyncState {
  const SyncState(this.phase, {this.user, this.at, this.error});
  final SyncPhase phase;
  final CloudUser? user;
  final DateTime? at;
  final String? error;
}

/// Signed in: merges with the cloud once, then pushes every change.
class SyncController extends Notifier<SyncState> {
  CloudSync? _sync;
  String? _uid;

  @override
  SyncState build() {
    final auth = ref.watch(authServiceProvider);
    ref.onDispose(() => _sync?.stop());
    if (!auth.available) return const SyncState(SyncPhase.unavailable);
    ref.listen(
      cloudUserProvider,
      (_, next) => _onUser(next.value),
      fireImmediately: true,
    );
    return const SyncState(SyncPhase.signedOut);
  }

  Future<void> _onUser(CloudUser? user) async {
    if (user?.uid == _uid) return;
    await _sync?.stop();
    _sync = null;
    _uid = user?.uid;
    if (user == null) {
      state = const SyncState(SyncPhase.signedOut);
      return;
    }
    await _run(user);
  }

  Future<void> _run(CloudUser user) async {
    state = SyncState(SyncPhase.syncing, user: user);
    try {
      final store = ref.read(cloudStoreProvider);
      final now = ref.read(clockProvider);
      final sync = CloudSync(
        games: ref.read(gameRepositoryProvider),
        seron: ref.read(seronRepositoryProvider),
        trophies: ref.read(trophyRepositoryProvider),
        prefs: ref.read(prefsRepositoryProvider),
        store: store,
        now: now,
        bovedas: ref.read(bovedaRepositoryProvider),
      )..ownerName = user.name;
      await sync.claim(user.uid);
      await sync.syncAll(user.uid);
      final standing = ref.read(seronStandingProvider);
      await store.writeProfile(user.uid, {
        'name': user.name,
        'email': user.email,
        'seron': standing.seron,
        'level': standing.level,
        'updatedAt': now().millisecondsSinceEpoch,
      });
      await sync.start(user.uid);
      if (_uid != user.uid) {
        await sync.stop();
        return;
      }
      _sync = sync;
      state = SyncState(SyncPhase.synced, user: user, at: now());
    } catch (e) {
      state = SyncState(SyncPhase.failed, user: user, error: '$e');
    }
  }

  /// Opens Google's sign-in. Null if the Controller backed out.
  Future<CloudUser?> signIn() => ref.read(authServiceProvider).signIn();

  /// Stops syncing; what's on this phone stays.
  Future<void> signOut() async {
    await _sync?.stop();
    _sync = null;
    await ref.read(authServiceProvider).signOut();
  }

  /// Merges again (after a failure, or to bring another phone's changes).
  Future<void> syncNow() async {
    final user = state.user;
    if (user == null) return;
    await _sync?.stop();
    _sync = null;
    await _run(user);
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
