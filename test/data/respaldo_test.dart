import 'dart:convert';

import 'package:constelar/data/backup/respaldo.dart';
import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_store.dart';

Respaldo _of(MemoryStore s, DateTime at) => Respaldo(
  games: s.games,
  seron: s.seron,
  trophies: s.trophies,
  prefs: s.prefs,
  bovedas: s.bovedas,
  movies: s.movies,
  now: () => at,
);

void main() {
  final at = DateTime(2026, 12, 17, 12);

  Future<MemoryStore> filled() async {
    final s = MemoryStore();
    await s.games.save(
      Game(
        id: 'g1',
        title: 'Estrella Lejana',
        status: GameStatus.jugando,
        hours: 12,
        addedAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 11, 1),
      ),
    );
    await s.movies.save(
      Movie(
        id: 'tmdb:1',
        title: 'Duna',
        status: MovieStatus.vista,
        addedAt: DateTime(2026, 9, 1),
        updatedAt: DateTime(2026, 9, 2),
        tmdbId: 1,
        rating: 4.5,
      ),
    );
    await s.bovedas.save(
      Boveda(
        id: 'b1',
        name: 'Favoritos',
        gameIds: const ['g1'],
        createdAt: DateTime(2026, 10, 2),
        updatedAt: DateTime(2026, 10, 2),
      ),
    );
    await s.prefs.set('avatar', 'luna');
    return s;
  }

  test(
    'a phone with nothing gets the whole library back from the file',
    () async {
      final text = await _of(await filled(), at).write();
      expect(jsonDecode(text)['kind'], Respaldo.kind);

      final fresh = MemoryStore();
      final got = await _of(fresh, at).read(text);
      expect(got.worlds, 1);
      expect(got.titles, 1);
      expect(got.at, at);
      final g = (await fresh.games.watchAll().first).single;
      expect(
        (g.title, g.status, g.hours),
        ('Estrella Lejana', GameStatus.jugando, 12),
      );
      final m = (await fresh.movies.watchAll().first).single;
      expect((m.title, m.rating), ('Duna', 4.5));
      expect((await fresh.bovedas.watchAll().first).single.gameIds, ['g1']);
      expect(await fresh.prefs.watch('avatar').first, 'luna');
    },
  );

  test(
    'bringing it back never deletes, and newer changes on the phone stay',
    () async {
      final phone = await filled();
      final text = await _of(phone, at).write();
      // After the file: a world changed, another added, the movie deleted.
      final g = (await phone.games.watchAll().first).single;
      await phone.games.save(
        g.copyWith(
          status: GameStatus.terminado,
          updatedAt: DateTime(2026, 12, 1),
        ),
      );
      await phone.games.save(
        Game(
          id: 'g2',
          title: 'Otro',
          status: GameStatus.pendiente,
          addedAt: DateTime(2026, 12, 2),
          updatedAt: DateTime(2026, 12, 2),
        ),
      );
      await phone.movies.delete('tmdb:1');
      // A deletion the real cloud hasn't got yet.
      const waiting = '{"games":{"gX":1}}';
      await phone.prefs.set(CloudSync.unsentKey, waiting);

      await _of(phone, at).read(text);
      final games = {
        for (final g in await phone.games.watchAll().first) g.id: g,
      };
      expect(games.keys, unorderedEquals(['g1', 'g2']));
      expect(games['g1']!.status, GameStatus.terminado, reason: 'newer stays');
      expect(
        (await phone.movies.watchAll().first).single.title,
        'Duna',
        reason: 'what the file has comes back',
      );
      expect(
        await phone.prefs.watch(CloudSync.unsentKey).first,
        waiting,
        reason: "the real cloud's waiting deletions are untouched",
      );
    },
  );

  test('a file that is not one is told apart', () async {
    final r = _of(MemoryStore(), at);
    await expectLater(r.read('hola'), throwsFormatException);
    await expectLater(r.read('{"kind":"otro"}'), throwsFormatException);
    await expectLater(
      r.read('{"kind":"constelar-respaldo","version":99,"collections":{}}'),
      throwsFormatException,
    );
  });
}
