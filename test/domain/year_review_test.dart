import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/stats/year_review.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

Game _g(
  String title, {
  GameStatus status = GameStatus.terminado,
  DateTime? finished,
  double? rating,
  List<String> genres = const [],
  String? platform,
  DateTime? added,
}) => Game(
  id: title,
  title: title,
  status: status,
  finishedAt: finished,
  rating: rating,
  genres: genres,
  platform: platform,
  addedAt: added ?? DateTime(2025, 6, 1),
  updatedAt: DateTime(2026, 6, 1),
);

Movie _m(
  String title, {
  MovieStatus status = MovieStatus.vista,
  int? runtime,
  List<String> directors = const [],
  List<DateTime> viewings = const [],
  double? rating,
  bool series = false,
  DateTime? seenAt,
}) => Movie(
  id: title,
  title: title,
  status: status,
  runtime: runtime,
  directors: directors,
  viewings: seenAt != null ? [seenAt] : viewings,
  rating: rating,
  isSeries: series,
  episodes: series ? 10 : null,
  addedAt: DateTime(2025, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

SeronEntry _e(String key, SeronSource source, int amount, DateTime at) =>
    SeronEntry(key: key, source: source, amount: amount, title: key, at: at);

void main() {
  test('Tsuki: stars of the year in order, hours the ledger saw added', () {
    final hades = _g(
      'Hades',
      finished: DateTime(2026, 3, 2),
      rating: 4,
      genres: ['roguelike'],
      platform: 'PC',
    );
    final celeste = _g(
      'Celeste',
      finished: DateTime(2026, 1, 20),
      rating: 5,
      genres: ['plataformas'],
      platform: 'Switch',
    );
    final old = _g('Outer Wilds', finished: DateTime(2025, 12, 30));
    final arrived = DateTime(2026, 2, 1, 10);
    final carried = _g(
      'Elden Ring',
      status: GameStatus.jugando,
      genres: ['rpg'],
      platform: 'PS5',
      added: arrived,
    );
    final ledger = [
      // 12 hours in Hades this year.
      _e('horas:titulo:hades', SeronSource.horas, 120, DateTime(2026, 2, 3)),
      // Hours from last year don't count.
      _e('horas:titulo:hades', SeronSource.horas, 500, DateTime(2025, 11, 3)),
      // What Elden Ring brought when it arrived isn't this year's hours.
      _e('horas:titulo:elden ring', SeronSource.horas, 900, arrived),
      // But what was added after is.
      _e(
        'horas:titulo:elden ring',
        SeronSource.horas,
        30,
        DateTime(2026, 4, 1),
      ),
      _e(
        'estrella:titulo:hades',
        SeronSource.estrella,
        50,
        DateTime(2026, 3, 2),
      ),
    ];
    final r = YearReview.of(
      year: 2026,
      games: [hades, celeste, old, carried],
      movies: const [],
      ledger: ledger,
    );
    expect(r.stars.map((g) => g.title), ['Celeste', 'Hades']);
    expect(r.hours, closeTo(15, 1e-9));
    expect(r.genre, 'roguelike');
    expect(r.platform, 'PC');
    expect(r.bestWorld?.title, 'Celeste');
    expect(r.seron, 120 + 900 + 30 + 50);
    expect(r.hasTsuki, isTrue);
    expect(r.hasSunny, isFalse);
  });

  test('Sunny: viewings and series of the year, minutes, months', () {
    final r = YearReview.of(
      year: 2026,
      games: const [],
      movies: [
        _m(
          'Chihiro',
          runtime: 125,
          directors: ['Miyazaki'],
          viewings: [DateTime(2026, 3, 1), DateTime(2026, 7, 9)],
          rating: 5,
        ),
        _m(
          'Totoro',
          runtime: 86,
          directors: ['Miyazaki'],
          viewings: [DateTime(2026, 7, 2)],
          rating: 4,
        ),
        _m('Dune', runtime: 155, viewings: [DateTime(2025, 5, 5)]),
        _m(
          'Dark',
          series: true,
          seenAt: DateTime(2026, 7, 20),
          directors: ['Baran bo Odar'],
        ),
        _m('Lost', series: true, seenAt: DateTime(2024, 7, 20)),
      ],
      ledger: [
        _e(
          'solenEpisodios:dark',
          SeronSource.solenEpisodios,
          300,
          DateTime(2026, 7, 10),
        ),
      ],
    );
    expect(r.moviesSeen, 2);
    expect(r.seriesFinished, 1);
    expect(r.seen.map((m) => m.title), ['Chihiro', 'Totoro', 'Dark']);
    expect(r.minutes, 125 * 2 + 86 + 300);
    expect(r.byMonth[2], 1);
    expect(r.byMonth[6], 3);
    expect(r.peakMonth, 6);
    expect(r.director, 'Miyazaki');
    expect(r.directorWorks, 2);
    expect(r.bestWork?.title, 'Chihiro');
    expect(r.solen, 300);
    expect(r.sky.map((s) => s.sunny), everyElement(isTrue));
    expect(r.sky.map((s) => s.day), [59, 182, 200]);
  });

  test('a director seen once is no headline', () {
    final r = YearReview.of(
      year: 2026,
      games: const [],
      movies: [
        _m('A', directors: ['X'], viewings: [DateTime(2026, 2, 1)]),
      ],
      ledger: const [],
    );
    expect(r.director, isNull);
  });

  test('days with light and the longest streak inside the year', () {
    final game = _g('Hades', status: GameStatus.jugando);
    final ledger = [
      for (final d in [
        DateTime(2025, 12, 30),
        DateTime(2025, 12, 31),
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 5, 10),
        DateTime(2026, 5, 11),
        DateTime(2026, 5, 12),
        DateTime(2026, 5, 13),
      ])
        _e(
          'horas:titulo:hades',
          SeronSource.horas,
          10,
          d.add(const Duration(hours: 20)),
        ),
    ];
    final r = YearReview.of(
      year: 2026,
      games: [game],
      movies: const [],
      ledger: ledger,
    );
    expect(r.activeDays, {0, 1, 129, 130, 131, 132});
    expect(r.longestStreak, 4);
    expect(r.isEmpty, isFalse);
  });

  test('an empty year is empty', () {
    final r = YearReview.of(
      year: 2026,
      games: const [],
      movies: const [],
      ledger: const [],
    );
    expect(r.isEmpty, isTrue);
    expect(r.peakMonth, isNull);
    expect(r.length, 365);
    expect(
      YearReview.of(
        year: 2028,
        games: const [],
        movies: const [],
        ledger: const [],
      ).length,
      366,
    );
  });

  test('which year, and when Inicio offers it', () {
    expect(YearReview.yearAt(DateTime(2026, 12, 14)), 2026);
    expect(YearReview.yearAt(DateTime(2027, 1, 10)), 2026);
    expect(YearReview.yearAt(DateTime(2027, 1, 16)), 2027);
    expect(YearReview.seasonAt(DateTime(2026, 12, 1)), isTrue);
    expect(YearReview.seasonAt(DateTime(2027, 1, 15)), isTrue);
    expect(YearReview.seasonAt(DateTime(2027, 1, 16)), isFalse);
    expect(YearReview.seasonAt(DateTime(2026, 11, 30)), isFalse);
  });
}
