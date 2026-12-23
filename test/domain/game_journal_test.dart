import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var now = DateTime(2026, 11, 30, 10);
  late MemoryGameRepository repo;
  late LibraryActions actions;

  setUp(() {
    now = DateTime(2026, 11, 30, 10);
    repo = MemoryGameRepository();
    actions = LibraryActions(repo, () => now);
  });

  Future<List<GameEvent>> journal(String id) => repo.watchEvents(id).first;

  test('every status a world goes through stays in its history', () async {
    final g = await actions.add(title: 'Hades', status: GameStatus.pendiente);
    now = now.add(const Duration(days: 1));
    await actions.setStatus(g, GameStatus.jugando);
    now = now.add(const Duration(days: 1));
    final playing = (await repo.watch(g.id).first)!;
    await actions.setStatus(playing, GameStatus.jugando); // no change, no line
    await actions.setStatus(playing, GameStatus.pendiente);
    now = now.add(const Duration(days: 1));
    final pending = (await repo.watch(g.id).first)!;
    await actions.update(
      pending.copyWith(status: GameStatus.terminado),
    ); // the edit sheet
    await actions.update(
      pending.copyWith(hours: 3, status: GameStatus.terminado),
    ); // same status

    final lines = await journal(g.id);
    expect(lines.map((e) => (e.kind, e.status)), [
      (GameEventKind.added, GameStatus.pendiente),
      (GameEventKind.status, GameStatus.jugando),
      (GameEventKind.status, GameStatus.pendiente),
      (GameEventKind.status, GameStatus.terminado),
    ]);
    expect(lines[1].at, DateTime(2026, 12, 1, 10));
  });

  test('a status picked on a copy from before keeps what came since', () async {
    final seen = await actions.add(title: 'Hades', status: GameStatus.jugando);
    await actions.edit(seen.id, (g) => g.copyWith(hours: 7));
    await actions.setStatus(seen, GameStatus.terminado);
    final g = (await repo.watch(seen.id).first)!;
    expect(g.status, GameStatus.terminado);
    expect(g.hours, 7);
  });

  test(
    'reviews: written as the world is, edited, deleted and undone',
    () async {
      final g = await actions.add(
        title: 'Celeste',
        status: GameStatus.terminado,
      );
      final r = await actions.addReview(g, text: '  Precioso  ', rating: 5);
      expect(r.status, GameStatus.terminado);
      expect(r.text, 'Precioso');

      await actions.editReview(r, text: 'Precioso y difícil', rating: null);
      var reviews = (await journal(g.id)).where((e) => e.isReview).toList();
      expect(reviews.single.text, 'Precioso y difícil');
      expect(reviews.single.editedAt, now, reason: 'for other phones');
      expect(reviews.single.rating, isNull);

      await actions.deleteReview(reviews.single);
      expect((await journal(g.id)).where((e) => e.isReview), isEmpty);
      await actions.restoreReview(reviews.single);
      reviews = (await journal(g.id)).where((e) => e.isReview).toList();
      expect(reviews.single.text, 'Precioso y difícil');
    },
  );
}
