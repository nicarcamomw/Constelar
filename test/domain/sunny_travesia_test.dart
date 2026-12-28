import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/solen.dart';
import 'package:constelar/domain/travesias/sunny_travesias.dart';
import 'package:constelar/domain/travesias/travesia.dart';
import 'package:constelar/l10n/l10n.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final wed = DateTime(2026, 11, 25, 21, 30); // a Wednesday
  final week = TravesiaPeriod.week(wed), month = TravesiaPeriod.month(wed);
  final before = DateTime(2026, 10, 1);

  Movie film(
    String title, {
    MovieStatus status = MovieStatus.vista,
    List<DateTime> seen = const [],
    DateTime? added,
    int? year = 2020,
    int? runtime = 120,
    List<String> genres = const ['drama'],
  }) => Movie(
    id: title,
    title: title,
    status: status,
    viewings: seen,
    year: year,
    runtime: runtime,
    genres: genres,
    addedAt: added ?? before,
    updatedAt: added ?? before,
  );

  Movie series(
    String title, {
    MovieStatus status = MovieStatus.viendo,
    int episodes = 10,
    int episodesSeen = 0,
    DateTime? added,
    List<DateTime> seen = const [],
    List<String> genres = const ['comedia'],
  }) => Movie(
    id: title,
    title: title,
    isSeries: true,
    status: status,
    episodes: episodes,
    episodesSeen: episodesSeen,
    viewings: seen,
    runtime: 45,
    genres: genres,
    addedAt: added ?? before,
    updatedAt: added ?? before,
  );

  Travesia ask(TravesiaKind kind, {TravesiaPeriod? p, String? genre}) =>
      Travesia(
        id: 'sunny:x:0',
        span: (p ?? week).span,
        kind: kind,
        target: 1,
        reward: 100,
        start: (p ?? week).start,
        end: (p ?? week).end,
        genre: genre,
      );

  /// Episodes seen on [at], as the ledger keeps them.
  SeronEntry episodes(Movie m, int minutes, DateTime at) => SeronEntry(
    key: 'solenEpisodios:${SolenRules.workKey(m)}',
    source: SeronSource.solenEpisodios,
    amount: minutes,
    title: m.title,
    at: at,
  );

  group('progress', () {
    test('movies count on the day they were seen, each time', () {
      final movies = [
        film('today', seen: [wed], added: wed),
        film('again', seen: [before, wed]),
        film('last week', seen: [DateTime(2026, 11, 22, 23)]),
        film('waiting', status: MovieStatus.porVer),
        series('not a movie', status: MovieStatus.vista, seen: [wed]),
      ];
      expect(SunnyProgress.of(ask(TravesiaKind.peliculas), [], movies), 2);
      expect(SunnyProgress.of(ask(TravesiaKind.horasSunny), [], movies), 4);
      expect(SunnyProgress.of(ask(TravesiaKind.diasSunny), [], movies), 1);
    });

    test('episodes add hours and days', () {
      final s = series('s', episodesSeen: 4);
      final ledger = [
        episodes(s, 90, DateTime(2026, 11, 24, 20)),
        episodes(s, 90, wed),
        episodes(s, 500, before),
      ];
      expect(SunnyProgress.of(ask(TravesiaKind.horasSunny), ledger, [s]), 3);
      expect(SunnyProgress.of(ask(TravesiaKind.diasSunny), ledger, [s]), 2);
      final both = [
        s,
        film('f', seen: [wed]),
      ];
      expect(
        SunnyProgress.of(ask(TravesiaKind.diasSunny), ledger, both),
        2,
        reason: 'the same day, once',
      );
    });

    test('telling where you are in a series is not a day of 30 hours', () {
      final s = series('s', episodes: 60, episodesSeen: 40, added: wed);
      expect(
        SunnyProgress.of(
          ask(TravesiaKind.horasSunny),
          [episodes(s, 1800, wed)],
          [s],
        ),
        8,
      );
    });

    test('a series finished counts; one added already finished does not', () {
      final done = series(
        'done',
        status: MovieStatus.vista,
        episodesSeen: 10,
        seen: [wed],
      );
      final old = series(
        'old',
        status: MovieStatus.vista,
        episodesSeen: 10,
        added: wed,
        seen: [wed],
      );
      final ledger = [episodes(old, 450, wed)];
      expect(SunnyProgress.of(ask(TravesiaKind.serie), ledger, [done, old]), 1);
      expect(SunnyProgress.of(ask(TravesiaKind.horasSunny), ledger, [old]), 0);
      expect(SunnyProgress.of(ask(TravesiaKind.diasSunny), ledger, [old]), 0);
    });

    test('a genre: a movie seen or a series finished', () {
      final t = ask(TravesiaKind.generoSunny, genre: 'terror');
      expect(
        SunnyProgress.of(t, [], [
          film('a', seen: [wed], genres: ['suspenso', 'terror']),
          film('b', seen: [wed]),
          series('c', genres: ['terror']),
        ]),
        1,
      );
    });

    test('what was waiting: a movie seen, a series begun', () {
      final t = ask(TravesiaKind.guardada);
      final begun = series('begun', episodesSeen: 1);
      final going = series('going', episodesSeen: 5);
      final ledger = [
        episodes(begun, 45, wed),
        episodes(going, 90, before),
        episodes(going, 45, wed),
      ];
      expect(
        SunnyProgress.of(t, ledger, [
          begun,
          going,
          film('kept', seen: [wed]),
          film('new', seen: [wed], added: wed),
          film('again', seen: [before, wed]),
        ]),
        2,
      );
    });

    test('a classic is from before 1990; with no year, not known', () {
      expect(
        SunnyProgress.of(ask(TravesiaKind.clasico), [], [
          film('a', year: 1989, seen: [wed]),
          film('b', year: 1990, seen: [wed]),
          film('c', year: null, seen: [wed]),
        ]),
        1,
      );
    });
  });

  group('planner', () {
    test('a first week and month, with movies waiting', () {
      final movies = [
        film('seen', seen: [before]),
        film('kept', status: MovieStatus.porVer, genres: ['terror']),
      ];
      final w = SunnyPlanner.plan(week, movies, const []);
      expect(w.map((t) => (t.id, t.kind, t.target)), [
        ('sunny:S2026-11-23:0', TravesiaKind.peliculas, 2),
        ('sunny:S2026-11-23:1', TravesiaKind.diasSunny, 3),
        ('sunny:S2026-11-23:2', TravesiaKind.guardada, 1),
      ]);
      final m = SunnyPlanner.plan(month, movies, const []);
      expect(m.map((t) => (t.kind, t.genre)), [
        (TravesiaKind.horasSunny, null),
        (TravesiaKind.clasico, null),
        (TravesiaKind.generoSunny, 'terror'),
      ]);
      for (final t in [...w, ...m]) {
        expect(t.isSunny, isTrue);
        expect(t.reward > 0 && t.reward % 25 == 0, isTrue);
        expect(t.credit(wed).source, SeronSource.solenTravesia);
        for (final code in ['es', 'en', 'ja']) {
          final l = lookupAppLocalizations(Locale(code));
          expect(l.travesiaTitle(t), isNotEmpty);
          expect(l.travesiaDescription(t), isNot(contains('terror')));
        }
      }
      expect(
        lookupAppLocalizations(const Locale('es')).travesiaDescription(w.first),
        'Ve 2 películas esta semana',
      );
    });

    test('nothing impossible is asked', () {
      // Kept this very week: seeing it wouldn't count as waiting.
      final fresh = [film('kept', status: MovieStatus.porVer, added: wed)];
      expect(
        SunnyPlanner.plan(week, fresh, const []).map((t) => t.kind),
        isNot(contains(TravesiaKind.guardada)),
      );
      // Only series: no movies asked by the week.
      final only = [series('s', episodes: 200)];
      expect(
        SunnyPlanner.plan(week, only, const []).first.kind,
        TravesiaKind.horasSunny,
      );
      // 200 episodes to go: not in a month. 10: yes.
      expect(
        SunnyPlanner.plan(month, only, const [])[1].kind,
        TravesiaKind.diasSunny,
      );
      expect(
        SunnyPlanner.plan(month, [series('t')], const [])[1].kind,
        TravesiaKind.serie,
      );
    });

    test('a series of unknown length is not one near its end', () {
      final unknown = Movie(
        id: 'tv:9',
        title: 'Unknown',
        status: MovieStatus.viendo,
        addedAt: before,
        updatedAt: before,
        isSeries: true,
        episodesSeen: 4,
      );
      expect(
        SunnyPlanner.plan(month, [unknown], const [])[1].kind,
        TravesiaKind.diasSunny,
      );
    });

    test('who only keeps series is asked for series', () {
      // One a week away from its end: finishing it.
      expect(
        SunnyPlanner.plan(week, [series('t')], const []).map((t) => t.kind),
        [TravesiaKind.horasSunny, TravesiaKind.diasSunny, TravesiaKind.serie],
      );
      // None: one movie at most, for a change.
      final far = [series('s', episodes: 200)];
      final last = SunnyPlanner.plan(week, far, const []).last;
      expect((last.kind, last.target), (TravesiaKind.peliculas, 1));
      expect(
        SunnyPlanner.plan(month, far, const []).map((t) => t.kind),
        isNot(contains(TravesiaKind.clasico)),
      );
    });

    test('three different ones, whatever the library holds', () {
      for (final movies in [
        <Movie>[],
        [
          film('a', seen: [before]),
        ],
        [film('a', status: MovieStatus.porVer, genres: [])],
        [series('b')],
        [series('b', status: MovieStatus.porVer, genres: [])],
      ]) {
        for (final p in [week, month]) {
          final plan = SunnyPlanner.plan(p, movies, const []);
          expect(plan.map((t) => t.kind).toSet(), hasLength(3));
        }
      }
    });

    test('it adapts by its own past, not by Tsuki\'s', () {
      final last = TravesiaPeriod.week(DateTime(2026, 11, 18));
      final movies = [
        film('a', seen: [before]),
      ];
      final past = SunnyPlanner.plan(last, movies, const []);
      int films(List<Travesia> history) =>
          SunnyPlanner.plan(week, movies, history).first.target;
      expect(films([past.first.completed(wed)]), 3);
      expect(films([past.first]), 1);
      expect(films(TravesiaPlanner.plan(last, const [], const [])), 2);
    });
  });
}
