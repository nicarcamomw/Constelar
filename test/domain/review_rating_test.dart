import 'package:constelar/data/repositories/memory_game_repository.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_event.dart';
import 'package:constelar/presentation/state/library_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final at = DateTime(2026, 11, 20);
  Game world() => Game(
    id: 'c',
    title: 'Celeste',
    status: GameStatus.terminado,
    addedAt: at,
    updatedAt: at,
  );

  Future<List<GameEvent>> reviews(MemoryGameRepository repo) async => [
    for (final e in await repo.watchEvents('c').first)
      if (e.kind == GameEventKind.review) e,
  ];

  test('a review\'s stars are the rating; editing the newest changes it, '
      'editing an older one doesn\'t', () async {
    final repo = MemoryGameRepository([world()]);
    final actions = LibraryActions(repo, () => at);

    await actions.reviewNow('c', text: 'Primera vez', rating: 3);
    expect((await repo.watch('c').first)!.rating, 3);
    await actions.reviewNow('c', text: '', rating: 5);
    expect((await repo.watch('c').first)!.rating, 5);

    final [older, newest] = await reviews(repo);
    await actions.editReview(older, text: 'Primera vez, dura', rating: 2);
    expect((await repo.watch('c').first)!.rating, 5);
    await actions.editReview(newest, text: 'Obra maestra', rating: 4);
    expect((await repo.watch('c').first)!.rating, 4);
  });
}
