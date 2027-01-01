import 'package:constelar/data/cloud/auth_service.dart';
import 'package:constelar/data/cloud/racha_relay.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/logic/avisos.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/racha_relay_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

class _FakeRelay implements RachaRelay {
  final registered = <String>[];
  final told = <(String, DateTime)>[];
  var answers = true;

  @override
  Future<void> register(String uid) async => registered.add(uid);

  @override
  Future<void> unregister(String uid) async {}

  @override
  Future<bool> lit(String uid, DateTime day) async {
    told.add((uid, day));
    return answers;
  }
}

/// Signed in and synced, as SyncController would be.
class _Synced extends SyncController {
  @override
  SyncState build() => const SyncState(
    SyncPhase.synced,
    user: CloudUser(uid: 'u1', name: 'Ana'),
  );
}

/// Signs in and out when told.
class _InAndOut extends _Synced {
  void put(SyncState s) => state = s;
}

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('the function sits beside the IGDB proxy, or where it\'s told', () {
    expect(
      rachaRelayUrl(
        explicit: '',
        igdb: 'https://us-central1-p.cloudfunctions.net/igdb',
      ).toString(),
      'https://us-central1-p.cloudfunctions.net/racha',
    );
    expect(
      rachaRelayUrl(
        explicit: '',
        igdb: 'https://us-central1-p.cloudfunctions.net/igdb/',
      ).toString(),
      'https://us-central1-p.cloudfunctions.net/racha',
    );
    expect(
      rachaRelayUrl(explicit: 'https://x.example/r', igdb: '').toString(),
      'https://x.example/r',
    );
    expect(rachaRelayUrl(explicit: '', igdb: ''), isNull);
  });

  test('this phone\'s name: made once, kept', () async {
    final prefs = MemoryPrefsRepository();
    final id = await deviceIdOf(prefs);
    expect(id, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(await deviceIdOf(prefs), id);
  });

  test(
    'a name that came with the library from another phone is left',
    () async {
      expect(nameTaken(null, 'aquí'), isFalse);
      expect(nameTaken({'token': 'aquí', 'at': 1}, 'aquí'), isFalse);
      expect(nameTaken({'token': 'el otro', 'at': 1}, 'aquí'), isTrue);

      final prefs = MemoryPrefsRepository();
      final old = await deviceIdOf(prefs);
      final id = await newDeviceId(prefs);
      expect(id, isNot(old));
      expect(await deviceIdOf(prefs), id);
    },
  );

  test('a push takes back exactly the calls of its day', () {
    final calls = planRachaAvisos(
      const Racha(length: 9, best: 9, start: null, today: false),
      DateTime(2026, 12, 14, 20),
    );
    expect(rachaCallIdsOn('2026-12-14'), {for (final a in calls) a.id});
    expect(
      rachaCallIdsOn('2026-12-15').intersection(rachaCallIdsOn('2026-12-14')),
      isEmpty,
    );
  });

  test(
    'signed in: listed, and the others told once when the day lights',
    () async {
      final now = DateTime(2026, 12, 14, 19);
      SeronEntry seen(int day, [int hour = 20]) => SeronEntry(
        key: 'vista:$day',
        source: SeronSource.solenVista,
        amount: 10,
        title: 'Película $day',
        at: DateTime(2026, 12, day, hour),
      );
      final store = MemoryStore(
        seron: MemorySeronRepository([seen(12), seen(13)]),
      );
      final relay = _FakeRelay();
      final container = ProviderContainer(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
          rachaRelayProvider.overrideWithValue(relay),
          syncControllerProvider.overrideWith(_Synced.new),
        ],
      );
      addTearDown(container.dispose);
      container.listen(rachaRelayKeeperProvider, (_, _) {});
      await _settle();
      expect(relay.registered, ['u1']);
      // Today still dark: nothing to tell.
      expect(relay.told, isEmpty);

      await store.seron.credit([
        SeronCredit(
          key: 'vista:14',
          source: SeronSource.solenVista,
          amount: 10,
          title: 'Película 14',
          at: now,
        ),
      ]);
      await _settle();
      expect(relay.told, [('u1', DateTime(2026, 12, 14))]);

      // Lit again, or the app opened again: told once a day.
      await store.seron.credit([
        SeronCredit(
          key: 'vista:14b',
          source: SeronSource.solenVista,
          amount: 10,
          title: 'Otra',
          at: now,
        ),
      ]);
      container.invalidate(rachaRelayKeeperProvider);
      container.listen(rachaRelayKeeperProvider, (_, _) {});
      await _settle();
      expect(relay.told, hasLength(1));
    },
  );

  test('signed out and in again, the phone goes back on the list', () async {
    final relay = _FakeRelay();
    final container = ProviderContainer(
      overrides: [
        ...MemoryStore().overrides,
        rachaRelayProvider.overrideWithValue(relay),
        syncControllerProvider.overrideWith(_InAndOut.new),
      ],
    );
    addTearDown(container.dispose);
    container.listen(rachaRelayKeeperProvider, (_, _) {});
    final sync = container.read(syncControllerProvider.notifier) as _InAndOut;
    final signedIn = container.read(syncControllerProvider);
    await _settle();
    expect(relay.registered, ['u1']);
    // Synced again without leaving: still on it.
    sync
      ..put(SyncState(SyncPhase.syncing, user: signedIn.user))
      ..put(signedIn);
    await _settle();
    expect(relay.registered, ['u1']);
    sync.put(const SyncState(SyncPhase.signedOut));
    await _settle();
    sync.put(signedIn);
    await _settle();
    expect(relay.registered, ['u1', 'u1']);
  });

  test('not heard (offline): told again the next time', () async {
    final now = DateTime(2026, 12, 14, 19);
    final store = MemoryStore(
      seron: MemorySeronRepository([
        for (final d in [12, 13, 14])
          SeronEntry(
            key: 'vista:$d',
            source: SeronSource.solenVista,
            amount: 10,
            title: 'P$d',
            at: DateTime(2026, 12, d, 9),
          ),
      ]),
    );
    final relay = _FakeRelay()..answers = false;
    final container = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
        rachaRelayProvider.overrideWithValue(relay),
        syncControllerProvider.overrideWith(_Synced.new),
      ],
    );
    addTearDown(container.dispose);
    container.listen(rachaRelayKeeperProvider, (_, _) {});
    await _settle();
    expect(relay.told, hasLength(1));
    relay.answers = true;
    container.invalidate(rachaRelayKeeperProvider);
    container.listen(rachaRelayKeeperProvider, (_, _) {});
    await _settle();
    expect(relay.told, hasLength(2));
  });

  test('lit with no connection: told once the phone is in step again, and '
      'never twice at once', () async {
    final now = DateTime(2026, 12, 14, 19);
    final store = MemoryStore(
      seron: MemorySeronRepository([
        SeronEntry(
          key: 'vista:14',
          source: SeronSource.solenVista,
          amount: 10,
          title: 'P14',
          at: now,
        ),
      ]),
    );
    final relay = _FakeRelay()..answers = false;
    final container = ProviderContainer(
      overrides: [
        ...store.overrides,
        clockProvider.overrideWithValue(() => now),
        rachaRelayProvider.overrideWithValue(relay),
        syncControllerProvider.overrideWith(_InAndOut.new),
      ],
    );
    addTearDown(container.dispose);
    container.listen(rachaRelayKeeperProvider, (_, _) {});
    final sync = container.read(syncControllerProvider.notifier) as _InAndOut;
    final synced = container.read(syncControllerProvider);
    await _settle();
    expect(relay.told, hasLength(1));
    relay.answers = true;
    for (var i = 0; i < 2; i++) {
      sync.put(SyncState(SyncPhase.syncing, user: synced.user));
      await Future<void>.delayed(Duration.zero);
      sync.put(synced);
      await _settle();
      expect(relay.told, hasLength(2));
    }
  });
}
