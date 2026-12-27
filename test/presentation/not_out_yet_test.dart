import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/tonight.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/presentation/state/estrenos_providers.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:constelar/presentation/state/travesia_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

/// What isn't out yet is kept and waited for, but never offered as something
/// to play or see now, nor asked for by a Travesía.
void main() {
  final kept = DateTime(2026, 9, 1);
  Game world(String id, String genre) => Game(
    id: id,
    title: id,
    status: GameStatus.pendiente,
    genres: [genre],
    addedAt: kept,
    updatedAt: kept,
  );
  Movie film(String id, String genre) => Movie(
    id: id,
    title: id,
    status: MovieStatus.porVer,
    genres: [genre],
    runtime: 90,
    addedAt: kept,
    updatedAt: kept,
  );
  final cache = ReleaseCache(
    items: {
      'g:coming': ReleaseInfo(date: DateTime(2026, 11, 20)),
      'g:out': ReleaseInfo(date: DateTime(2026, 11, 19)),
      'film': ReleaseInfo(date: DateTime(2027, 1, 5)),
      'g:unknown': const ReleaseInfo(),
    },
  );

  test('out from its day on, whatever the hour', () {
    expect(cache.comingAfter(DateTime(2026, 11, 19, 23)), {'coming', 'film'});
    expect(cache.comingAfter(DateTime(2026, 11, 20)), {'film'});
  });

  test('a film still to come is not for tonight', () {
    final picks = tonightMovies(
      [film('film', 'Drama'), film('seen soon', 'Drama')],
      DateTime(2026, 11, 19, 16),
      notYet: {'film'},
    );
    expect([for (final p in picks) p.item.id], ['seen soon']);
  });

  test('no Travesía is made of what is not out yet', () async {
    final store = MemoryStore();
    await store.games.saveAll([world('coming', 'Puzle'), world('out', 'RPG')]);
    await store.movies.save(film('film', 'Drama'));
    final far = ReleaseInfo(date: DateTime(2030));
    await store.prefs.set(
      'estrenos',
      ReleaseCache(items: {'g:coming': far, 'film': far}).encode(),
    );
    // Each month picks its genre by itself.
    for (var month = 1; month <= 12; month++) {
      final now = DateTime(2027, month, 10, 12);
      final c = ProviderContainer(
        overrides: [
          ...store.overrides,
          clockProvider.overrideWithValue(() => now),
        ],
      );
      c.listen(travesiasToPlanProvider, (_, _) {});
      for (var i = 0; i < 50 && c.read(travesiasToPlanProvider).isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final plan = c.read(travesiasToPlanProvider);
      expect(plan, isNotEmpty);
      final genres = [
        for (final t in plan)
          if (t.kind == TravesiaKind.genero ||
              t.kind == TravesiaKind.generoSunny)
            t.genre,
      ];
      expect(genres, isNot(contains('Puzle')));
      expect(genres, isNot(contains('Drama')));
      // "One you had kept", with nothing kept that can be seen.
      expect(plan.map((t) => t.kind), isNot(contains(TravesiaKind.guardada)));
      expect(c.read(notOutYetProvider), contains('film'));
      c.dispose();
    }
  });
}
