import 'dart:math';

import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/drift_game_repository.dart';
import 'package:constelar/data/repositories/drift_seron_repository.dart';
import 'package:constelar/data/repositories/movie_repositories.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// The big tables are kept in memory and read by what changed (KeptRows):
/// whatever is done to them, what's told is what the database holds.
void main() {
  late AppDatabase db;
  final at = DateTime(2026, 12, 27, 20);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Game game(String id, [double hours = 0]) => Game(
    id: id,
    title: id,
    status: GameStatus.jugando,
    genres: const ['RPG'],
    hours: hours,
    addedAt: at,
    updatedAt: at,
  );
  Movie movie(String id, [double? rating]) => Movie(
    id: id,
    title: id,
    status: MovieStatus.porVer,
    rating: rating,
    addedAt: at,
    updatedAt: at,
  );
  SeronEntry line(String key, int amount, DateTime when) => SeronEntry(
    key: key,
    source: SeronSource.mundo,
    amount: amount,
    title: key,
    at: when,
  );
  List<Game> byId(List<Game> all) =>
      [...all]..sort((a, b) => a.id.compareTo(b.id));
  Future<void> rest() => Future<void>.delayed(const Duration(milliseconds: 20));

  for (final seed in [1, 2, 3]) {
    test(
      'games: anything, at once, and it is what the table has ($seed)',
      () async {
        final repo = DriftGameRepository(db);
        final r = Random(seed);
        final told = [<Game>[], <Game>[]];
        final subs = [
          for (final (i, _) in told.indexed)
            repo.watchAll().listen((all) => told[i] = all),
        ];
        for (var round = 0; round < 25; round++) {
          final writes = <Future<void>>[];
          for (var k = 0; k < r.nextInt(8); k++) {
            final id = 'g${r.nextInt(30)}';
            writes.add(switch (r.nextInt(12)) {
              < 6 => repo.save(game(id, r.nextInt(9).toDouble())),
              < 9 => repo.delete(id),
              9 => repo.saveAll([
                for (var j = 0; j < 12; j++) game('g${r.nextInt(30)}', j * 1.0),
              ]),
              10 => repo.watchAll().first,
              _ when r.nextInt(4) == 0 => repo.clearAll(),
              _ => Future<void>.delayed(Duration.zero),
            });
            if (r.nextBool()) await writes.last;
          }
          await Future.wait(writes);
          // Asked right after the last write: it's already there.
          // (In its order but for one taken and put back at once, which stays
          // where it was until the next start.)
          final now = byId(await DriftGameRepository(db).watchAll().first);
          expect(byId(await repo.watchAll().first), now);
          await rest();
          expect(told.map(byId), [now, now]);
        }
        for (final s in subs) {
          await s.cancel();
        }
      },
    );

    test('the journal: written, rewritten and taken ($seed)', () async {
      final repo = DriftGameRepository(db);
      final r = Random(seed);
      var told = <GameEvent>[];
      final sub = repo.watchAllEvents().listen((all) => told = all);
      GameEvent review(int n) => GameEvent(
        gameId: 'g${n % 5}',
        kind: GameEventKind.review,
        text: '$n',
        at: at,
      );
      final written = <GameEvent>[];
      for (var round = 0; round < 40; round++) {
        final writes = <Future<void>>[];
        for (var k = 0; k < r.nextInt(6); k++) {
          final one = written.isEmpty
              ? null
              : written[r.nextInt(written.length)];
          writes.add(switch (r.nextInt(20)) {
            < 9 => repo.addEvent(review(k)).then(written.add),
            < 12 => repo.addEvents([review(k), review(k + 1)]),
            < 15 when one != null => repo.updateEvent(
              one.copyWith(text: 'x$round', editedAt: at),
            ),
            < 18 when one != null => repo.deleteEvent(one.id!),
            19 when r.nextInt(4) == 0 => repo.clearAll(),
            _ => repo.watchAllEvents().first,
          });
          if (r.nextBool()) await writes.last;
        }
        await Future.wait(writes);
        List<Object?> said(List<GameEvent> all) => [
          for (final e in all) (e.id, e.gameId, e.text, e.editedAt),
        ];
        final now = said(await DriftGameRepository(db).watchAllEvents().first);
        expect(said(await repo.watchAllEvents().first), now);
        await rest();
        expect(said(told), now);
      }
      await sub.cancel();
    });

    test('the ledger: added, woven and taken, in its order ($seed)', () async {
      final repo = DriftSeronRepository(db);
      final r = Random(seed);
      var told = <SeronEntry>[];
      final sub = repo.watchEntries().listen((all) => told = all);
      for (var round = 0; round < 40; round++) {
        final writes = <Future<void>>[];
        for (var k = 0; k < r.nextInt(5); k++) {
          final key = 'k${r.nextInt(20)}';
          final when = at.subtract(Duration(hours: r.nextInt(6)));
          writes.add(switch (r.nextInt(10)) {
            < 6 => repo.credit([
              SeronCredit(
                key: key,
                source: SeronSource.mundo,
                amount: 10 + r.nextInt(300),
                title: key,
                at: when,
              ),
            ]),
            < 9 => repo.weave([line(key, 5 + r.nextInt(200), when)]),
            _ => repo.forget({key, 'k0'}),
          });
          if (r.nextBool()) await writes.last;
        }
        await Future.wait(writes);
        final now = await DriftSeronRepository(db).watchEntries().first;
        expect(await repo.watchEntries().first, now);
        await rest();
        expect(told, now);
      }
      await sub.cancel();
    });
  }

  test('what did not change stays the same object, and nothing is told for '
      'a write that changes nothing', () async {
    final repo = DriftMovieRepository(db);
    await repo.saveAll([movie('a'), movie('b'), movie('c')]);
    final told = <List<Movie>>[];
    final sub = repo.watchAll().listen(told.add);
    await rest();
    await repo.save(movie('b', 4));
    await rest();
    expect(told, hasLength(2));
    expect(told[1].map((m) => m.id), ['a', 'b', 'c']);
    expect(told[1][0], same(told[0][0]));
    expect(told[1][2], same(told[0][2]));
    expect(told[1][1].rating, 4);
    await repo.save(movie('b', 4));
    await rest();
    expect(told, hasLength(2));
    await sub.cancel();
  });

  test(
    'a write that did not come through the repository is seen too',
    () async {
      final repo = DriftGameRepository(db);
      await repo.saveAll([game('a'), game('b')]);
      var told = <Game>[];
      final sub = repo.watchAll().listen((all) => told = all);
      await rest();
      await DriftGameRepository(db).save(game('b', 7));
      await rest();
      expect(told.last.hours, 7);
      await (db.delete(db.games)..where((g) => g.id.equals('a'))).go();
      await rest();
      expect(told.map((g) => g.id), ['b']);
      await sub.cancel();
    },
  );
}
