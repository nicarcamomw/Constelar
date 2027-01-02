import 'package:constelar/data/cloud/cloud_sync.dart';
import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/drift_game_repository.dart';
import 'package:constelar/domain/entities/camino.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/rango.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t = DateTime(2026, 12);
  final camino = Camino.start(
    now: t,
    hours: 1.5,
    total: 8,
    name: 'A "1"\n2',
  ).arrive(now: t, hours: 3, at: 4, note: 'Falta la tarjeta');
  final game = Game(
    id: 'r',
    title: 'Resident Evil 2',
    status: GameStatus.jugando,
    addedAt: t,
    updatedAt: t,
    camino: camino,
    logros: {'hats-off': t, 'never-ending-rain': DateTime(2026, 12, 3)},
    hallados: const {'c:mr-raccoons': 9, 'j:tyrant': 1},
    rango: Rango.start(
      RangoKind.rango,
      Marca(at: t, tier: 4, level: 2, season: 4, note: 'Antiaéreos'),
    ).told(Marca(at: t, tier: 5, season: 4)),
  );

  test('kept on the phone, and let go', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final games = DriftGameRepository(db);
    await games.save(game);
    expect((await games.watchAll().first).single, game);
    await games.save(
      game.copyWith(
        camino: null,
        logros: const {},
        hallados: const {},
        rango: null,
      ),
    );
    final now = (await games.watchAll().first).single;
    expect(now.camino, isNull);
    expect(now.logros, isEmpty);
    expect(now.hallados, isEmpty);
    expect(now.rango, isNull);
  });

  test('a phone from before it opens as it was, with room for one', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          // As schema 17 made them.
          raw.execute(
            'CREATE TABLE games (id TEXT NOT NULL PRIMARY KEY, '
            'title TEXT NOT NULL, status INTEGER NOT NULL, '
            "genres TEXT NOT NULL DEFAULT '[]', platform TEXT, "
            'hours REAL NOT NULL DEFAULT 0, '
            'progress INTEGER NOT NULL DEFAULT 0, rating REAL, notes TEXT, '
            'cover_url TEXT, igdb_id INTEGER, added_at INTEGER NOT NULL, '
            'updated_at INTEGER NOT NULL, finished_at INTEGER, '
            'owned INTEGER NOT NULL DEFAULT 0, capsule TEXT)',
          );
          raw.execute(
            'INSERT INTO games (id, title, status, added_at, updated_at) '
            "VALUES ('h', 'Hades', 0, 1764360000, 1764360000)",
          );
          raw.execute('PRAGMA user_version = 17');
        },
      ),
    );
    addTearDown(db.close);
    final games = DriftGameRepository(db);
    final g = (await games.watchAll().first).single;
    expect((g.title, g.camino), ('Hades', null));
    await games.save(
      g.copyWith(
        camino: camino,
        logros: game.logros,
        hallados: game.hallados,
        rango: game.rango,
      ),
    );
    final now = (await games.watchAll().first).single;
    expect(now.camino, camino);
    expect(now.logros, game.logros);
    expect(now.hallados, game.hallados);
    expect(now.rango, game.rango);
  });

  test('through the cloud (and the backup), the same', () {
    expect(CloudSync.gameFromDoc('r', CloudSync.gameToDoc(game)), game);
  });
}
