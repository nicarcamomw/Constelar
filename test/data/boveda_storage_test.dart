import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/boveda_repositories.dart';
import 'package:constelar/domain/entities/boveda.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t = DateTime(2026, 12, 1);

  test('a phone from before notes and covers keeps its Bóvedas', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          // As schema 14 made it.
          ..execute(
            'CREATE TABLE bovedas (id TEXT NOT NULL, name TEXT NOT NULL, '
            "game_ids TEXT NOT NULL DEFAULT '[]', "
            'is_public INTEGER NOT NULL DEFAULT 1 CHECK (is_public IN (0, 1)), '
            'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, '
            'PRIMARY KEY (id))',
          )
          ..execute(
            "INSERT INTO bovedas VALUES ('b', 'Lluvia', '[\"x\",\"y\"]', 0, "
            '1764547200, 1764547200)',
          )
          ..execute(
            'CREATE TABLE movies (id TEXT NOT NULL PRIMARY KEY, '
            'title TEXT NOT NULL)',
          )
          ..execute(
            'CREATE TABLE games (id TEXT NOT NULL PRIMARY KEY, '
            'title TEXT NOT NULL)',
          )
          ..execute('PRAGMA user_version = 14'),
      ),
    );
    addTearDown(db.close);
    final repo = DriftBovedaRepository(db);
    final b = (await repo.watchAll().first).single;
    expect((b.name, b.isPublic), ('Lluvia', false));
    expect(b.gameIds, ['x', 'y']);
    expect((b.note, b.coverId), (null, null));

    await repo.save(b.copyWith(note: 'Para días grises', coverId: 'x'));
    final now = (await repo.watchAll().first).single;
    expect((now.note, now.coverId), ('Para días grises', 'x'));
    await repo.save(now.copyWith(note: null, coverId: null));
    final after = (await repo.watchAll().first).single;
    expect((after.note, after.coverId), (null, null));
  });

  test('put in order: those not seen stay where they are', () {
    final b = Boveda(
      id: 'b',
      name: 'b',
      // Seen as d, c, a: "gone" isn't in the library any more.
      gameIds: const ['a', 'gone', 'c', 'd'],
      createdAt: t,
      updatedAt: t,
    );
    expect(b.ordered(['a', 'd', 'c']), ['c', 'gone', 'd', 'a']);
    // One taken out meanwhile doesn't come back.
    expect(b.ordered(['z', 'a', 'd', 'c']), ['c', 'gone', 'd', 'a']);
  });

  test('a note is trimmed, cut whole letters at a time, or none', () {
    expect(Boveda.noteOf('  '), isNull);
    expect(Boveda.noteOf(' hola '), 'hola');
    expect(Boveda.noteOf('🌧' * 400)!.runes.length, Boveda.maxNote);
  });
}
