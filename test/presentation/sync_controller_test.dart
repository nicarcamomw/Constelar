import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/presentation/state/cloud_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';
import 'account_test.dart' show FakeAuth;

/// A cloud that refuses while [down].
class _FlakyCloud extends MemoryCloudStore {
  var down = false;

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

  Future<void> signedIn(WidgetTester tester) async {
    store = MemoryStore(games: MemoryGameRepository([game('h')]));
    cloud = _FlakyCloud();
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
    expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
  }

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
    await sync.syncNow();
    await pump(tester);
    expect(c.read(syncControllerProvider).phase, SyncPhase.synced);
    expect(await store.games.watchAll().first, isEmpty);
    expect(cloud.data['u1/games']!['h']!['deleted'], isTrue);
    c.dispose();
    await pump(tester);
  });
}
