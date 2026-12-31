import 'dart:async';

import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/presentation/navigation/launch_cover.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/travesia_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';
import 'account_test.dart' show FakeAuth;

/// A cloud that refuses while [down].
class _FlakyCloud extends MemoryCloudStore {
  var down = false;

  @override
  Future<Map<String, Map<String, Object?>>> readAll(
    String uid,
    String collection,
  ) async {
    if (down) throw StateError('down');
    return super.readAll(uid, collection);
  }

  @override
  Future<void> writeAll(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> docs,
  ) async {
    if (down) throw StateError('down');
    return super.writeAll(uid, collection, docs);
  }

  @override
  Future<void> deleteUser(String uid, Iterable<String> collections) async {
    if (down) throw StateError('down');
    return super.deleteUser(uid, collections);
  }
}

void main() {
  final at = DateTime(2026, 11, 30);
  Game game(String id) => Game(
    id: id,
    title: id,
    status: GameStatus.jugando,
    addedAt: at,
    updatedAt: at,
  );

  late MemoryStore store;
  late _FlakyCloud cloud;
  late ProviderContainer c;

  Future<void> pump(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> signedIn(WidgetTester tester, {bool down = false}) async {
    store = MemoryStore(games: MemoryGameRepository([game('h')]));
    cloud = _FlakyCloud()..down = down;
    c = ProviderContainer(
      overrides: [
        ...store.overrides,
        authServiceProvider.overrideWithValue(FakeAuth()),
        cloudStoreProvider.overrideWithValue(cloud),
      ],
    );
    c.listen(syncControllerProvider, (_, _) {});
    await c.read(syncControllerProvider.notifier).signIn();
    await pump(tester);
    expect(
      c.read(syncControllerProvider).phase,
      down ? SyncPhase.failed : SyncPhase.synced,
    );
  }

  group('the cloud on its way up as the app opens', () {
    ProviderContainer opening({bool cloud = true}) {
      store = MemoryStore(games: MemoryGameRepository([game('h')]));
      final c = ProviderContainer(
        overrides: [
          ...store.overrides,
          if (cloud) authServiceProvider.overrideWithValue(FakeAuth()),
          cloudStoreProvider.overrideWithValue(_FlakyCloud()),
        ],
      );
      addTearDown(c.dispose);
      addTearDown(() {
        firebaseReady = cloudStarting = false;
        cloudStarted = null;
      });
      return c;
    }

    testWidgets('nothing waits for it: theirs is taken as on its way, and '
        'the account comes once it is up', (tester) async {
      final c = opening();
      final up = Completer<void>();
      startCloud(c, () => up.future).ignore();
      c.listen(syncControllerProvider, (_, _) {});
      expect(c.read(syncControllerProvider).arriving, isTrue);
      up.complete();
      await tester.pump();
      await tester.pump();
      expect(cloudStarting, isFalse);
      expect(c.read(syncControllerProvider).phase, SyncPhase.signedOut);
      await c.read(syncControllerProvider.notifier).signIn();
      await pump(tester);
      expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    });

    testWidgets('it fails, or never answers: the app goes on as with none', (
      tester,
    ) async {
      for (final fails in [true, false]) {
        final c = opening(cloud: false);
        final started = startCloud(
          c,
          () => fails ? Future.error('no Play') : Completer<void>().future,
          patience: const Duration(seconds: 2),
        );
        c.listen(syncControllerProvider, (_, _) {});
        expect(c.read(syncControllerProvider).arriving, isTrue);
        await tester.pump(const Duration(seconds: 2));
        await started;
        expect(cloudStarting, isFalse);
        expect(
          c.read(syncControllerProvider).phase,
          SyncPhase.unavailable,
          reason: 'fails: $fails',
        );
      }
    });

    testWidgets('it syncs once the app has opened, not while', (tester) async {
      addTearDown(LaunchCover.reset);
      LaunchCover.raise();
      final c = opening();
      c.listen(syncControllerProvider, (_, _) {});
      await c.read(syncControllerProvider.notifier).signIn();
      await pump(tester);
      expect(c.read(syncControllerProvider).arriving, isTrue);
      LaunchCover.reset();
      await pump(tester);
      expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    });
  });

  testWidgets('a change that could not go up, sent later: synced again', (
    tester,
  ) async {
    await signedIn(tester);
    cloud.down = true;
    await store.games.save(game('c'));
    await pump(tester);
    expect(c.read(syncControllerProvider).phase, SyncPhase.failed);
    cloud.down = false;
    await store.games.save(game('d'));
    await pump(tester);
    expect(cloud.data['u1/games']!.keys, containsAll(['c', 'd']));
    expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    c.dispose();
    await pump(tester);
  });

  testWidgets('the account could not be deleted: not said to be synced, and '
      'what is deleted meanwhile goes with the next sync', (tester) async {
    await signedIn(tester);
    cloud.down = true;
    final sync = c.read(syncControllerProvider.notifier);
    await expectLater(sync.deleteAccount(clearPhone: false), throwsStateError);
    expect(c.read(syncControllerProvider).phase, SyncPhase.failed);
    await store.games.delete('h');
    await pump(tester);
    cloud.down = false;
    // Never by itself: they were leaving.
    sync.resumed();
    await tester.pump(const Duration(hours: 1));
    expect(c.read(syncControllerProvider).phase, SyncPhase.failed);
    await sync.syncNow();
    await pump(tester);
    expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    expect(await store.games.watchAll().first, isEmpty);
    expect(cloud.data['u1/games']!['h']!['deleted'], isTrue);
    c.dispose();
    await pump(tester);
  });

  testWidgets('a sync that failed before starting is tried again by itself', (
    tester,
  ) async {
    await signedIn(tester, down: true);
    await tester.pump(const Duration(seconds: 20));
    await pump(tester);
    expect(c.read(syncControllerProvider).phase, SyncPhase.failed);
    cloud.down = false;
    await tester.pump(const Duration(minutes: 1));
    await pump(tester);
    expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    expect(cloud.data['u1/games']!.keys, ['h']);
    c.dispose();
    await pump(tester);
  });

  testWidgets('and at once when the app is looked at again, also after the '
      'last try', (tester) async {
    await signedIn(tester, down: true);
    for (final wait in SyncController.retryAfter) {
      await tester.pump(wait);
      await pump(tester);
    }
    expect(c.read(syncControllerProvider).phase, SyncPhase.failed);
    cloud.down = false;
    await tester.pump(const Duration(hours: 2));
    expect(
      c.read(syncControllerProvider).phase,
      SyncPhase.failed,
      reason: 'it no longer tries on its own',
    );
    c.read(syncControllerProvider.notifier).resumed();
    await pump(tester);
    expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    c.dispose();
    await pump(tester);
  });

  testWidgets('signed out, nothing is tried again', (tester) async {
    await signedIn(tester, down: true);
    await c.read(syncControllerProvider.notifier).signOut();
    cloud.down = false;
    await tester.pump(const Duration(hours: 1));
    expect(c.read(syncControllerProvider).phase, SyncPhase.signedOut);
    expect(cloud.data, isEmpty);
    c.dispose();
    await pump(tester);
  });

  testWidgets('looked at again after a while, it brings what other phones '
      'changed; right after, it does not ask', (tester) async {
    var now = DateTime(2026, 12, 23, 12);
    store = MemoryStore();
    cloud = _FlakyCloud();
    c = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
        authServiceProvider.overrideWithValue(FakeAuth()),
        cloudStoreProvider.overrideWithValue(cloud),
      ],
    );
    c.listen(syncControllerProvider, (_, _) {});
    final sync = c.read(syncControllerProvider.notifier);
    await sync.signIn();
    await pump(tester);
    await cloud.writeAll('u1', 'games', {'c': CloudSync.gameToDoc(game('c'))});
    now = now.add(const Duration(minutes: 5));
    sync.resumed();
    await pump(tester);
    expect(await store.games.watchAll().first, isEmpty);
    now = now.add(const Duration(minutes: 6));
    sync.resumed();
    await pump(tester);
    expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    expect((await store.games.watchAll().first).single.id, 'c');
    c.dispose();
    await pump(tester);
  });

  testWidgets('no Travesía is planned or paid while the library is landing', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 23, 12);
    store = MemoryStore();
    await store.travesias.addAll(
      TravesiaPlanner.plan(TravesiaPeriod.week(now), const [], const []),
    );
    // Hours enough for it, already in the ledger.
    await store.seron.credit([
      SeronCredit(
        key: 'horas:igdb:1',
        source: SeronSource.horas,
        amount: 50 * SeronRules.perHour,
        title: 'h',
        at: now,
      ),
    ]);
    c = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
        syncControllerProvider.overrideWith(_Landing.new),
      ],
    );
    c
      ..listen(travesiasDueProvider, (_, _) {})
      ..listen(travesiasToPlanProvider, (_, _) {});
    await pump(tester);
    expect(c.read(travesiasDueProvider), isEmpty);
    expect(c.read(travesiasToPlanProvider), isEmpty);
    (c.read(syncControllerProvider.notifier) as _Landing).land();
    await pump(tester);
    expect(c.read(travesiasDueProvider), isNotEmpty);
    expect(c.read(travesiasToPlanProvider), isNotEmpty, reason: "the month's");
    c.dispose();
    await pump(tester);
  });
}

/// A sync whose library is landing until told.
class _Landing extends SyncController {
  @override
  SyncState build() => const SyncState(SyncPhase.syncing);

  void land() => state = const SyncState(SyncPhase.syncing, merged: true);
}
