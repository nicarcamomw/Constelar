import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/avisos.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/racha.dart';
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
        Aviso(kind: AvisoKind.game, key: key, title: '', at: now, route: '');
    expect(a('g:a').id, a('g:a').id);
    expect(a('g:a').id, isNot(a('g:b').id));
    expect(a('tv:1@2026-12-11').id, greaterThanOrEqualTo(0));
  });

  group('the streak about to go out', () {
    Racha racha(int length, {required bool today}) => Racha(
      length: length,
      best: length,
      start: DateTime(2026, 12),
      today: today,
    );

    test('calls tonight if today is empty, tomorrow if it counts', () {
      final tonight = planRachaAviso(racha(5, today: false), now)!;
      expect(tonight.at, DateTime(2026, 12, 7, 21));
      expect(tonight.days, 5);
      final tomorrow = planRachaAviso(racha(6, today: true), now)!;
      expect(tomorrow.at, DateTime(2026, 12, 8, 21));
      // Each night its own: taking back one never touches the other.
      expect(tomorrow.id, isNot(tonight.id));
      expect(tonight.key, 'racha@2026-12-07');
      expect(tomorrow.key, 'racha@2026-12-08');
      // The last day of a month rolls over.
      expect(
        planRachaAviso(racha(6, today: true), DateTime(2026, 12, 31, 8))!.at,
        DateTime(2027, 1, 1, 21),
      );
    });

    test('says nothing late, for one day, or with none', () {
      final late = DateTime(2026, 12, 7, 21, 30);
      expect(planRachaAviso(racha(5, today: false), late), isNull);
      expect(planRachaAviso(racha(1, today: true), now), isNull);
      expect(planRachaAviso(Racha.none, now), isNull);
    });

    test('waits among the releases, in its place', () {
      final plan = planAvisos(
        games: [game('a')],
        movies: const [],
        cache: ReleaseCache(
          items: {'g:a': ReleaseInfo(date: DateTime(2026, 12, 8))},
        ),
        now: now,
        racha: racha(3, today: true),
      );
      expect(plan.map((a) => a.key), ['g:a', 'racha@2026-12-08']);
    });
  });

  group('the streak\'s call, made to measure', () {
    Racha racha(int length, {bool today = false, int? best}) => Racha(
      length: length,
      best: best ?? length,
      start: DateTime(2026, 12),
      today: today,
    );

    test(
      'an hour after the day usually lights, on a quarter, within reach',
      () {
        expect(rachaNoticeMinute(null), 21 * 60);
        expect(rachaNoticeMinute(19 * 60 + 7), 20 * 60);
        expect(rachaNoticeMinute(19 * 60 + 8), 20 * 60 + 15);
        // Never in the afternoon, never too late to light it.
        expect(rachaNoticeMinute(9 * 60), 18 * 60);
        expect(rachaNoticeMinute(23 * 60 + 30), 21 * 60 + 30);
        final call = planRachaAvisos(
          racha(4),
          now,
          usualMinute: 20 * 60,
        ).single;
        expect(call.at, DateTime(2026, 12, 7, 21));
      },
    );

    test('a long streak has its last call an hour before midnight', () {
      final calls = planRachaAvisos(racha(9), now);
      expect(calls.map((a) => a.at), [
        DateTime(2026, 12, 7, 21),
        DateTime(2026, 12, 7, 23),
      ]);
      expect(calls.last.racha!.last, isTrue);
      expect(calls.first.id, isNot(calls.last.id));
      // Past the first, the last one still calls.
      final late = planRachaAvisos(racha(9), DateTime(2026, 12, 7, 22));
      expect(late.single.racha!.last, isTrue);
      expect(planRachaAviso(racha(9), DateTime(2026, 12, 7, 22)), isNull);
      // Short ones, only the first.
      expect(planRachaAvisos(racha(6), now), hasLength(1));
    });

    test('says what it\'s worth: the best there\'s been, a milestone', () {
      expect(planRachaAvisos(racha(6), now).single.racha!.milestone, 7);
      expect(planRachaAvisos(racha(8), now).first.racha!.milestone, isNull);
      expect(planRachaAvisos(racha(8), now).first.racha!.best, isTrue);
      expect(
        planRachaAvisos(racha(8, best: 20), now).first.racha!.best,
        isFalse,
      );
    });

    test('names what lights the day; a new one is scheduled again', () {
      final hades = game('h', GameStatus.jugando);
      final plan = planAvisos(
        games: [hades],
        movies: const [],
        cache: const ReleaseCache(),
        now: now,
        racha: racha(4),
      );
      final call = plan.single.racha!;
      expect(call.worldId, 'h');
      expect(call.seriesId, isNull);
      final without = planAvisos(
        games: const [],
        movies: const [],
        cache: const ReleaseCache(),
        now: now,
        racha: racha(4),
      );
      expect(without.single.signature, isNot(plan.single.signature));
    });
  });
}
