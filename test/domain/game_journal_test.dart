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

  test('a world deleted right after an edit stays deleted', () async {
    final slow = _SlowRepository();
    final actions = LibraryActions(slow, () => now);
    final g = await actions.add(title: 'Hades', status: GameStatus.jugando);
    final edit = actions.edit(g.id, (g) => g.copyWith(hours: 1));
    await Future<void>.delayed(Duration.zero);
    await actions.delete(g);
    await edit;
    expect(await slow.watch(g.id).first, isNull);
    // And its undo brings it back.
    await actions.restore(g);
    expect((await slow.watch(g.id).first)?.title, 'Hades');
  });

  test('a session of a world no longer here leaves nothing behind', () async {
    expect(await actions.addSession('gone', 2, now), isFalse);
    expect(await journal('gone'), isEmpty);
    final g = await actions.add(title: 'Hades', status: GameStatus.jugando);
    expect(await actions.addSession(g.id, 1.5, now), isTrue);
    expect((await repo.watch(g.id).first)!.hours, 1.5);
    expect((await journal(g.id)).last.hours, 1.5);
  });

  test('a session keeps its note, and its hours follow it', () async {
    final g = await actions.add(title: 'Hades', status: GameStatus.jugando);
    Future<double> hours() async => (await repo.watch(g.id).first)!.hours;
    await actions.edit(g.id, (g) => g.copyWith(hours: 3));
    final yesterday = now.subtract(const Duration(days: 1));
    await actions.addSession(g.id, 2, yesterday, note: ' Llegué\nal Elíseo ');
    var last = (await actions.lastSession(g.id))!;
    expect(last.at, yesterday);
    expect(last.hours, 2);
    expect(last.note, 'Llegué\nal Elíseo');
    expect(await hours(), 5);

    // Rewritten: only what changed moves the world's hours.
    await actions.editSession(last, hours: 1.5, note: '');
    last = (await actions.lastSession(g.id))!;
    expect((last.hours, last.note), (1.5, null));
    expect(last.editedAt, now);
    expect(await hours(), 4.5);

    // Taken away and put back, its hours with it.
    await actions.deleteSession(last);
    expect(await actions.lastSession(g.id), isNull);
    expect(await hours(), 3);
    await actions.restoreSession(last);
    expect((await actions.lastSession(g.id))!.hours, 1.5);
    expect(await hours(), 4.5);
  });

  test('quarters of an hour stay as they are, session after session', () async {
    final g = await actions.add(title: 'Hades', status: GameStatus.jugando);
    Future<double> hours() async => (await repo.watch(g.id).first)!.hours;
    await actions.edit(g.id, (g) => g.copyWith(hours: 2.25));
    await actions.addSession(g.id, 1, now);
    expect(await hours(), 3.25);
    await actions.deleteSession((await actions.lastSession(g.id))!);
    expect(await hours(), 2.25);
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

  test('kept twice in a row, a world is in the library once, as last '
      'said', () async {
    final now = DateTime(2026, 12, 28, 12);
    final repo = MemoryGameRepository(const []);
    final actions = LibraryActions(repo, () => now);
    Game seen(String title, int? igdbId) => Game(
      id: 'igdb:$igdbId',
      title: title,
      status: GameStatus.pendiente,
      igdbId: igdbId,
      addedAt: now,
      updatedAt: now,
    );

    // Two touches before the library says it's there.
    final [first, second] = await Future.wait([
      actions.keep(seen('Celeste', 1), GameStatus.pendiente),
      actions.keep(seen('Celeste', 1), GameStatus.jugando),
    ]);
    expect(second.id, first.id);
    // Another by the same name is another.
    await actions.keep(seen('Celeste', 2), GameStatus.pendiente);

    final all = await repo.watchAll().first;
    expect(
      {for (final g in all) g.igdbId: g.status},
      {1: GameStatus.jugando, 2: GameStatus.pendiente},
    );
    expect(all, hasLength(2));
    expect(
      [for (final e in await repo.watchEvents(first.id).first) e.kind],
      [GameEventKind.added, GameEventKind.status],
    );
  });
}

/// A phone that takes a moment to save.
class _SlowRepository extends MemoryGameRepository {
  @override
  Future<void> save(Game game) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await super.save(game);
  }
}
