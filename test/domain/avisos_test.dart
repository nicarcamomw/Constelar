import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/avisos.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 7, 20);
  Game game(String id, [GameStatus status = GameStatus.pendiente]) => Game(
    id: id,
    title: 'Juego $id',
    status: status,
    igdbId: 1,
    addedAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
  );
  Movie series(String id, [MovieStatus status = MovieStatus.viendo]) => Movie(
    id: 'tv:$id',
    tmdbId: int.parse(id),
    isSeries: true,
    title: 'Serie $id',
    status: status,
    addedAt: DateTime(2026, 10, 1),
    updatedAt: DateTime(2026, 10, 1),
  );

  test('notices for what is still to come, soonest first', () {
    final cache = ReleaseCache(
      items: {
        'g:a': ReleaseInfo(date: DateTime(2026, 12, 20)),
        'g:b': ReleaseInfo(date: DateTime(2026, 12, 7)), // today, 10:00 passed
        'g:c': ReleaseInfo(date: DateTime(2026, 12, 9)), // already playing
        'tv:1': ReleaseInfo(
          date: DateTime(2026, 12, 4),
          next: DateTime(2026, 12, 11),
        ),
        'tv:2': ReleaseInfo(next: DateTime(2026, 12, 8)), // dropped
      },
    );
    final plan = planAvisos(
      games: [game('a'), game('b'), game('c', GameStatus.jugando)],
      movies: [series('1'), series('2', MovieStatus.abandonada)],
      cache: cache,
      now: now,
    );
    expect(plan.map((a) => a.key), ['tv:1@2026-12-11', 'g:a']);
    expect(plan.first.at, DateTime(2026, 12, 11, episodeNoticeHour));
    expect(plan.first.route, '/pelicula/tv%3A1');
    expect(plan.last.at, DateTime(2026, 12, 20, gameNoticeHour));
    expect(plan.last.route, '/juego/a');
  });

  test('ids are stable and differ per release', () {
    Aviso a(String key) =>
        Aviso(kind: EstrenoKind.game, key: key, title: '', at: now, route: '');
    expect(a('g:a').id, a('g:a').id);
    expect(a('g:a').id, isNot(a('g:b').id));
    expect(a('tv:1@2026-12-11').id, greaterThanOrEqualTo(0));
  });
}
