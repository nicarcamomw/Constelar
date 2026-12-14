import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/auth_service.dart';
import '../../data/cloud/cloud_store.dart';
import '../../data/cloud/cloud_sync.dart';
import '../../data/cloud/racha_relay.dart' show devicesCollection;
import 'boveda_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'racha_relay_providers.dart';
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
  const SyncState(
    this.phase, {
    this.user,
    this.at,
    this.error,
    this.merged = false,
  });
  final SyncPhase phase;
  final CloudUser? user;
  final DateTime? at;
  final String? error;

  /// While syncing: what the cloud had is already on this phone, and only
  /// sending what's new is left.
  final bool merged;

  /// The cloud's library is still landing here.
  bool get arriving => phase == SyncPhase.syncing && !merged;
}

/// Signed in: merges with the cloud once, then pushes every change.
class SyncController extends Notifier<SyncState> {
  CloudSync? _sync;
  String? _uid;

  /// Bumped by every run: a run that finds it changed (signed out, another
  /// user, a newer run) stops instead of finishing on top of it.
  int _run = 0;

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
    _uid = user?.uid;
    _run++;
    final old = _sync;
    _sync = null;
    await old?.stop();
    if (user == null) {
      state = const SyncState(SyncPhase.signedOut);
      return;
    }
    await _start(user);
  }

  Future<void> _start(CloudUser user) async {
    final run = ++_run;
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
        movies: ref.read(movieRepositoryProvider),
      )..ownerName = user.name;
      sync.onError = (e) {
        if (run == _run) {
          state = SyncState(SyncPhase.failed, user: user, error: '$e');
        }
      };
      await sync.claim(user.uid);
      await sync.syncAll(
        user.uid,
        onMerged: () {
          if (run == _run) {
            state = SyncState(SyncPhase.syncing, user: user, merged: true);
          }
        },
      );
      if (run != _run) return;
      final standing = ref.read(seronStandingProvider);
      await store.writeProfile(user.uid, {
        'name': user.name,
        'email': user.email,
        'seron': standing.seron,
        'level': standing.level,
        'updatedAt': now().millisecondsSinceEpoch,
      });
      await sync.start(user.uid);
      if (run != _run) {
        await sync.stop();
        return;
      }
      _sync = sync;
      state = SyncState(SyncPhase.synced, user: user, at: now());
    } catch (e) {
      if (run == _run) {
        state = SyncState(SyncPhase.failed, user: user, error: '$e');
      }
    }
  }

  /// Gets Google ready, for a screen that offers signing in.
  Future<void> warmUp() => ref.read(authServiceProvider).warmUp();

  /// Opens Google's sign-in. Null if the Controller backed out.
  Future<CloudUser?> signIn() => ref.read(authServiceProvider).signIn();

  /// Stops syncing; what's on this phone stays.
  Future<void> signOut() async {
    _run++;
    final old = _sync;
    _sync = null;
    await old?.stop();
    // While still signed in: off the account's list of phones.
    if (state.user case final user?) {
      await ref.read(rachaRelayProvider).unregister(user.uid);
    }
    await ref.read(authServiceProvider).signOut();
  }

  /// Deletes the account: asks Google again who this is, stops syncing,
  /// erases everything of theirs in the cloud (their copy and their public
  /// Bóvedas) and the account itself. With [clearPhone], what's on this phone
  /// goes too; otherwise it stays, belonging to no account.
  /// False if they backed out of Google's sign-in (nothing was deleted).
  Future<bool> deleteAccount({required bool clearPhone}) async {
    final user = state.user;
    final auth = ref.read(authServiceProvider);
    if (user == null) return false;
    if (!await auth.reauthenticate()) return false;
    _run++;
    final old = _sync;
    _sync = null;
    await old?.stop();
    await ref.read(cloudStoreProvider).deleteUser(user.uid, [
      ...CloudSync.collections,
      devicesCollection,
    ]);
    await auth.deleteUser();
    final sync = CloudSync(
      games: ref.read(gameRepositoryProvider),
      seron: ref.read(seronRepositoryProvider),
      trophies: ref.read(trophyRepositoryProvider),
      prefs: ref.read(prefsRepositoryProvider),
      store: ref.read(cloudStoreProvider),
      now: ref.read(clockProvider),
      bovedas: ref.read(bovedaRepositoryProvider),
      movies: ref.read(movieRepositoryProvider),
    );
    if (clearPhone) await sync.clearLocal();
    await ref.read(prefsRepositoryProvider).set(CloudSync.ownerKey, '');
    _uid = null;
    state = const SyncState(SyncPhase.signedOut);
    return true;
  }

  /// Merges again (after a failure, or to bring another phone's changes).
  /// A second tap while one runs does nothing.
  Future<void> syncNow() async {
    final user = state.user;
    if (user == null || state.phase == SyncPhase.syncing) return;
    final old = _sync;
    _sync = null;
    await old?.stop();
    await _start(user);
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
