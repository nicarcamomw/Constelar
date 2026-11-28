import 'package:constelar/data/local/database.dart';
import 'package:constelar/data/repositories/drift_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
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
}

