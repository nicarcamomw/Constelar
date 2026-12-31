import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/cloud/auth_service.dart';
import '../../data/cloud/cloud_mirror.dart';
import '../../data/cloud/crash_reports.dart';
import '../../data/cloud/cloud_store.dart';
import '../../data/cloud/cloud_sync.dart';
import '../../data/cloud/racha_relay.dart' show devicesCollection;
import '../navigation/launch_cover.dart';
import 'boveda_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'racha_relay_providers.dart';
import 'seron_providers.dart';
import 'sky_providers.dart';
import 'travesia_providers.dart' show travesiaRepositoryProvider;
import 'words_left.dart';

/// Set by main once Firebase is up (the Android app). Off on the web preview
/// and in tests: there, the cloud simply isn't there.
var firebaseReady = false;

/// The cloud is on its way up: the app opens meanwhile, without it.
var cloudStarting = false;

/// Done once the cloud is up, or known not to be; null if it never started.
Future<void>? cloudStarted;

/// Gets the cloud up with [bringUp], without keeping anyone waiting: what
/// reads it before then is told it's on its way ([SyncState.arriving]), and
/// reads it again after. Past [patience] the app goes on as with none; up
/// later, it's taken then.
Future<void> startCloud(
  ProviderContainer c,
  Future<void> Function() bringUp, {
  Duration patience = const Duration(seconds: 12),
}) {
  cloudStarting = true;
  void settled({required bool up}) {
    firebaseReady = up;
    cloudStarting = false;
    c
      ..invalidate(authServiceProvider)
      ..invalidate(cloudStoreProvider)
      ..invalidate(rachaRelayProvider)
      ..invalidate(syncControllerProvider);
  }

  return cloudStarted = bringUp()
      .then((_) => settled(up: true), onError: (Object _) => settled(up: false))
      .timeout(patience, onTimeout: () => settled(up: false));
}

final authServiceProvider = Provider<AuthService>(
  (ref) => firebaseReady ? FirebaseAuthService() : const NoAuthService(),
);

final cloudStoreProvider = Provider<CloudStore>(
  (ref) => firebaseReady ? FirestoreCloudStore() : MemoryCloudStore(),
);

/// What the cloud had the last time this phone looked.
final cloudMirrorProvider = Provider<CloudMirror>(
  (ref) => kIsWeb
      ? MemoryCloudMirror()
      : DriftCloudMirror(ref.watch(databaseProvider)),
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

  /// How long after a sync that failed it's tried again by itself, a little
  /// longer each time; then it waits for the app to be looked at again.
  static const retryAfter = [
    Duration(seconds: 15),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
  ];
  Timer? _retry;
  int _tries = 0;

  /// Whether what failed may be tried again without being asked to (an
  /// account that couldn't be deleted isn't).
  bool _mayRetry = false;

  @override
  SyncState build() {
    final auth = ref.watch(authServiceProvider);
    ref.onDispose(() {
      _retry?.cancel();
      _sync?.stop();
    });
    // Nobody known yet, and what's theirs may be on its way.
    if (cloudStarting) return const SyncState(SyncPhase.syncing);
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
    final run = ++_run;
    _calm();
    final old = _sync;
    _sync = null;
    await old?.stop();
    // Signed in or out again while it stopped: that one goes on.
    if (run != _run) return;
    if (user == null) {
      state = const SyncState(SyncPhase.signedOut);
      return;
    }
    await _start(user);
  }

  CloudSync _newSync() => CloudSync(
    games: ref.read(gameRepositoryProvider),
    seron: ref.read(seronRepositoryProvider),
    trophies: ref.read(trophyRepositoryProvider),
    prefs: ref.read(prefsRepositoryProvider),
    store: ref.read(cloudStoreProvider),
    now: ref.read(clockProvider),
    bovedas: ref.read(bovedaRepositoryProvider),
    movies: ref.read(movieRepositoryProvider),
    travesias: ref.read(travesiaRepositoryProvider),
    mirror: ref.read(cloudMirrorProvider),
    publishes: ref.read(publicBovedasOpenProvider),
  );

  /// Nothing failed, or it's no longer this run's business: no more tries.
  void _calm() {
    _retry?.cancel();
    _retry = null;
    _tries = 0;
    _mayRetry = false;
  }

  void _failed(CloudUser user, Object error, [StackTrace? stack]) {
    CrashReports.report(error, stack, doing: 'syncing');
    state = SyncState(SyncPhase.failed, user: user, error: '$error');
    _mayRetry = true;
    if (_retry != null || _tries >= retryAfter.length) return;
    _retry = Timer(retryAfter[_tries++], () {
      _retry = null;
      _again().ignore();
    });
  }

  /// Looked at again after this long, the app asks what other phones did.
  static const staleAfter = Duration(minutes: 10);

  /// The app is looked at again: what failed is tried now, not later, and
  /// what other phones changed meanwhile comes.
  void resumed() {
    final stale = switch (state) {
      SyncState(phase: SyncPhase.failed) => _mayRetry,
      SyncState(phase: SyncPhase.synced, :final at?) =>
        ref.read(clockProvider)().difference(at) >= staleAfter,
      _ => false,
    };
    if (!stale) return;
    _tries = 0;
    _again().ignore();
  }

  Future<void> _start(CloudUser user, {bool full = false}) async {
    final run = ++_run;
    state = SyncState(SyncPhase.syncing, user: user);
    final now = ref.read(clockProvider);
    // Held from the start: also while it merges, or after it failed, it
    // notes what's deleted here, until something else stops it.
    final sync = _sync = _newSync()..ownerName = user.name;
    var whole = false;
    Object? trouble;
    void settle() {
      if (run != _run || !whole) return;
      if (trouble case final e?) return _failed(user, e);
      _calm();
      state = SyncState(SyncPhase.synced, user: user, at: now());
    }

    sync
      ..onError = (e) {
        trouble = e;
        settle();
      }
      // A change that couldn't go up went with a later one.
      ..onSent = () {
        if (trouble == null) return;
        trouble = null;
        settle();
      };
    try {
      // Not on top of the app opening: Inicio is getting ready on this same
      // thread.
      await LaunchCover.opened;
      if (run != _run) return;
      await sync.claim(user.uid);
      if (run != _run) return;
      await sync.syncAll(
        user.uid,
        full: full,
        onMerged: () {
          if (run != _run) return;
          state = SyncState(SyncPhase.syncing, user: user, merged: true);
          // From here every change goes up as it happens, without waiting
          // for the merge's own upload (on a slow connection, long).
          sync.start(user.uid).ignore();
        },
      );
      if (run != _run) return;
      final standing = ref.read(seronStandingProvider);
      await ref.read(cloudStoreProvider).writeProfile(user.uid, {
        'name': user.name,
        'email': user.email,
        'seron': standing.seron,
        'level': standing.level,
        'updatedAt': now().millisecondsSinceEpoch,
      });
      whole = true;
      settle();
    } catch (e, stack) {
      if (run == _run) _failed(user, e, stack);
    }
  }

  /// Gets Google ready, for a screen that offers signing in.
  Future<void> warmUp() => ref.read(authServiceProvider).warmUp();

  /// Opens Google's sign-in. Null if the Controller backed out.
  Future<CloudUser?> signIn() => ref.read(authServiceProvider).signIn();

  /// Stops syncing; what's on this phone stays.
  Future<void> signOut() async {
    _run++;
    ref.read(wordsLeftProvider).clear();
    _calm();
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
    final run = ++_run;
    ref.read(wordsLeftProvider).clear();
    _calm();
    final old = _sync;
    _sync = null;
    await old?.stop();
    try {
      // Whatever of it is gone after this, even if it fails halfway, is no
      // longer known to be there.
      await ref.read(cloudMirrorProvider).clear();
      await ref.read(cloudStoreProvider).deleteUser(user.uid, [
        ...CloudSync.collections,
        devicesCollection,
      ]);
      await auth.deleteUser();
    } catch (e) {
      // Still theirs: said as not synced (a tap syncs again), and what's
      // deleted here meanwhile is noted for then.
      if (run == _run) {
        _sync = _newSync()..keepDeletions();
        state = SyncState(SyncPhase.failed, user: user, error: '$e');
      }
      rethrow;
    }
    if (clearPhone) await _newSync().clearLocal();
    await ref.read(prefsRepositoryProvider).set(CloudSync.ownerKey, '');
    _uid = null;
    state = const SyncState(SyncPhase.signedOut);
    return true;
  }

  /// Merges again (after a failure, or to bring another phone's changes),
  /// reading the whole cloud. A second tap while one runs does nothing.
  Future<void> syncNow() {
    if (state.phase != SyncPhase.syncing) _tries = 0;
    return _again(full: true);
  }

  Future<void> _again({bool full = false}) async {
    final user = state.user;
    if (user == null || state.phase == SyncPhase.syncing) return;
    _retry?.cancel();
    _retry = null;
    // Said from now: stopping what was there may take a moment, and a second
    // call meanwhile does nothing.
    final run = ++_run;
    state = SyncState(SyncPhase.syncing, user: user);
    final old = _sync;
    _sync = null;
    await old?.stop();
    if (run == _run) await _start(user, full: full);
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
