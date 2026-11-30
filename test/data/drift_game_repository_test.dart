import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/drift_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftGameRepository repo;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftGameRepository(db);
  });

  tearDown(() => db.close());

  final at = DateTime(2026, 11, 28, 20, 15);
  final elden = Game(
    id: 'elden',
    title: 'Elden Ring',
    status: GameStatus.completo,
    genres: const ['Soulslike', 'RPG'],
    platform: 'PC',
    hours: 142.5,
    progress: 100,
    rating: 5,
    notes: 'Malenia, nunca más',
    addedAt: at,
    updatedAt: at,
    finishedAt: at,
  );

  test('saves and reads back every field', () async {
    await repo.save(elden);
    expect(await repo.watch('elden').first, elden);
  });

  test('save is an upsert, delete removes', () async {
    await repo.save(elden);
    await repo.save(elden.copyWith(hours: 150, rating: null));
    final all = await repo.watchAll().first;
    expect(all, hasLength(1));
    expect(all.single.hours, 150);
    expect(all.single.rating, isNull);
    await repo.delete('elden');
    expect(await repo.watchAll().first, isEmpty);
    expect(await repo.watch('elden').first, isNull);
  });

  test('watchAll emits on change', () async {
    final emissions = repo.watchAll().map((g) => g.length);
    expectLater(emissions, emitsInOrder([0, 1]));
    await Future<void>.delayed(Duration.zero);
    await repo.save(elden);
  });

  test(
    'a world\'s journal: lines in order, a review edited and deleted',
    () async {
      final added = await repo.addEvent(
        GameEvent(
          gameId: 'elden',
          kind: GameEventKind.added,
          status: GameStatus.pendiente,
          at: at,
        ),
      );
      expect(added.id, isNotNull);
      await repo.addEvent(
        GameEvent(
          gameId: 'elden',
          kind: GameEventKind.status,
          status: GameStatus.jugando,
          at: at.add(const Duration(days: 2)),
        ),
      );
      final review = await repo.addEvent(
        GameEvent(
          gameId: 'elden',
          kind: GameEventKind.review,
          status: GameStatus.jugando,
          rating: 4,
          text: 'Bien',
          at: at.add(const Duration(days: 3)),
        ),
      );
      await repo.addEvent(
        GameEvent(gameId: 'otro', kind: GameEventKind.added, at: at),
      );

      var lines = await repo.watchEvents('elden').first;
      expect(lines.map((e) => e.kind), [
        GameEventKind.added,
        GameEventKind.status,
        GameEventKind.review,
      ]);
      expect(lines.last, review);

      await repo.updateEvent(
        review.copyWith(text: 'Una obra maestra', rating: 5),
      );
      lines = await repo.watchEvents('elden').first;
      expect(lines.last.text, 'Una obra maestra');
      expect(lines.last.rating, 5);

      await repo.deleteEvent(review.id!);
      expect(await repo.watchEvents('elden').first, hasLength(2));
    },
  );
}
