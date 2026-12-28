import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/avisos.dart';
import 'package:constelar/domain/logic/estrenos.dart';
import 'package:constelar/domain/logic/racha.dart';
import 'package:constelar/domain/logic/release_day.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/travesias/travesia.dart';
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

  test('no launch is told on a year\'s last day when only the year is '
      'known', () {
    final last = DateTime(2026, 12, 31);
    final plan = planAvisos(
      games: [game('a'), game('b'), game('c')],
      movies: const [],
      cache: ReleaseCache(
        items: {
          'g:a': ReleaseInfo(date: last),
          'g:b': ReleaseInfo(date: last, said: DatePrecision.day),
          'g:c': ReleaseInfo(
            date: DateTime(2027, 3, 31),
            said: DatePrecision.quarter,
          ),
        },
      ),
      now: now,
    );
    expect(plan.map((a) => a.key), ['g:b']);
  });

  test('ids are stable and differ per release', () {
    Aviso a(String key) =>
        Aviso(kind: AvisoKind.game, key: key, title: '', at: now, route: '');
    expect(a('g:a').id, a('g:a').id);
    expect(a('g:a').id, isNot(a('g:b').id));
    expect(a('tv:1@2026-12-11').id, greaterThanOrEqualTo(0));
  });

  group("a Travesía's last day", () {
    Travesia t(
      String id,
      TravesiaKind kind,
      int target, {
      int reward = 100,
      DateTime? end,
      DateTime? done,
    }) => Travesia(
      id: id,
      span: TravesiaSpan.semana,
      kind: kind,
      target: target,
      reward: reward,
      start: DateTime(2026, 12, 7),
      end: end ?? DateTime(2026, 12, 14),
      completedAt: done,
    );

    test('is told only when a day can still do it', () {
      expect(travesiaInReach(t('a', TravesiaKind.horas, 7), 3), isTrue);
      expect(travesiaInReach(t('a', TravesiaKind.horas, 7), 2), isFalse);
      expect(travesiaInReach(t('a', TravesiaKind.horas, 4), 0), isFalse);
      expect(travesiaInReach(t('a', TravesiaKind.dias, 4), 3), isTrue);
      expect(travesiaInReach(t('a', TravesiaKind.dias, 4), 2), isFalse);
      expect(travesiaInReach(t('a', TravesiaKind.clasico, 1), 0), isTrue);
      expect(travesiaInReach(t('a', TravesiaKind.terminar, 2), 1), isFalse);
      expect(travesiaInReach(t('a', TravesiaKind.dias, 4), 4), isFalse);
      expect(
        travesiaInReach(t('a', TravesiaKind.dias, 4, done: now), 3),
        isFalse,
      );
    });

    test('one for all that end together, the nearest to done', () {
      final plan = planTravesiaAvisos([
        (travesia: t('S:0', TravesiaKind.horas, 6), progress: 4),
        (travesia: t('sunny:S:1', TravesiaKind.peliculas, 5), progress: 4),
        (
          travesia: t('M:0', TravesiaKind.dias, 9, end: DateTime(2027)),
          progress: 8,
        ),
      ], now);
      expect(plan.map((a) => a.key), [
        'travesia@2026-12-14',
        'travesia@2027-01-01',
      ]);
      expect(plan.first.travesia!.id, 'sunny:S:1');
      expect(plan.first.route, '/travesias?mundo=sunny');
      expect(plan.first.at, DateTime(2026, 12, 13, travesiaNoticeHour));
      expect(plan.last.at, DateTime(2026, 12, 31, travesiaNoticeHour));
      // Another step in it: told again as it stands.
      final (:progress, :travesia) = (
        travesia: t('S:0', TravesiaKind.horas, 6),
        progress: 5,
      );
      expect(
        planTravesiaAvisos([
          (travesia: travesia, progress: progress),
        ], now).single.signature,
        isNot(
          planTravesiaAvisos([
            (travesia: travesia, progress: 4),
          ], now).single.signature,
        ),
      );
    });

    test('its hour past, nothing', () {
      expect(
        planTravesiaAvisos([
          (travesia: t('S:0', TravesiaKind.dias, 3), progress: 2),
        ], DateTime(2026, 12, 13, 12)),
        isEmpty,
      );
    });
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
