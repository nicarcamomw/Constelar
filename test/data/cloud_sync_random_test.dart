import 'dart:math';

import 'package:constelar/data/cloud/cloud_mirror.dart';
import 'package:constelar/data/cloud/cloud_store.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/data/repositories/memory_seron_repository.dart';
import 'package:constelar/data/repositories/prefs_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:flutter_test/flutter_test.dart';

/// Three phones doing anything, in any order: watching or closed, syncing or
/// not. Whatever happened, once each has synced they hold the same.
void main() {
  test('three phones end up the same, whatever they did', () async {
    for (var seed = 0; seed < 150; seed++) {
      final rnd = Random(seed);
      var at = DateTime(2026, 12, 1);
      final cloud = MemoryCloudStore()..clock = () => at;
      final games = [for (var i = 0; i < 3; i++) MemoryGameRepository()];
      final syncs = [
        for (final g in games)
          CloudSync(
            games: g,
            seron: MemorySeronRepository(),
            trophies: MemoryTrophyRepository(),
            prefs: MemoryPrefsRepository(),
            store: cloud,
            now: () => at,
            mirror: MemoryCloudMirror(),
            debounce: Duration.zero,
          ),
      ];
      Future<void> breathe() async {
        for (var i = 0; i < 4; i++) {
          await Future<void>.delayed(Duration.zero);
        }
      }

      for (var step = 0; step < 25; step++) {
        at = at.add(Duration(seconds: 1 + rnd.nextInt(400)));
        final p = rnd.nextInt(3), id = 'g${rnd.nextInt(3)}';
        final g = await games[p].watch(id).first;
        switch (rnd.nextInt(8)) {
          case 0:
            await syncs[p].stop();
          case 1 || 2:
            await syncs[p].stop();
            await syncs[p].syncAll('u');
            if (rnd.nextBool()) await syncs[p].start('u');
          case 3:
            await games[p].delete(id);
          case _ when g == null:
            await games[p].save(
              Game(
                id: id,
                title: 't$step',
                status: GameStatus.pendiente,
                addedAt: at,
                updatedAt: at,
              ),
            );
          case 4:
            await games[p].save(g.copyWith(notes: 'n$step', updatedAt: at));
          case 5:
            await games[p].save(g.copyWith(hours: g.hours + 1, updatedAt: at));
          case _:
            await games[p].save(
              g.withStatus(GameStatus.values[rnd.nextInt(4)], at),
            );
        }
        if (rnd.nextBool()) await breathe();
      }
      await breathe();
      for (final s in [...syncs, ...syncs]) {
        at = at.add(const Duration(seconds: 5));
        await s.stop();
        await s.syncAll('u');
      }
      Future<Map<String, Object?>> held(int p) async => {
        for (final g in await games[p].watchAll().first)
          g.id: CloudSync.gameToDoc(g),
      };
      final alive = {
        for (final e in (cloud.data['u/games'] ?? const {}).entries)
          if (e.value['deleted'] != true) e.key: e.value,
      };
      for (var p = 0; p < 3; p++) {
        expect(await held(p), alive, reason: 'seed $seed, phone $p');
      }
      final writes = cloud.writes;
      for (final s in syncs) {
        await s.syncAll('u');
        await s.stop();
      }
      expect(cloud.writes, writes, reason: 'seed $seed: nothing left to tell');
    }
  });
}
