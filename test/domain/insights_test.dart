import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/seron.dart';
import 'package:constelar/domain/stats/insights.dart';
import 'package:flutter_test/flutter_test.dart';

Game g(
  String title,
  GameStatus s, {
  double hours = 0,
  List<String> genres = const [],
  String? platform,
  double? rating,
  DateTime? finished,
}) {
  final at = DateTime(2026, 1, 1);
  return Game(
    id: title,
    title: title,
    status: s,
    hours: hours,
    genres: genres,
    platform: platform,
    rating: rating,
    addedAt: at,
    updatedAt: at,
    finishedAt: finished,
  );
}

void main() {
  final now = DateTime(2026, 11, 29);
  final games = [
    g(
      'Hades',
      GameStatus.terminado,
      hours: 48,
      genres: ['Roguelike', 'Acción'],
      platform: 'Switch',
      rating: 5,
      finished: DateTime(2026, 11, 3),
    ),
    g(
      'Celeste',
      GameStatus.completo,
      hours: 12,
      genres: ['Plataformas', 'Indie'],
      platform: 'PC',
      rating: 4,
      finished: DateTime(2026, 9, 20),
    ),
    g(
      'Hollow Knight',
      GameStatus.jugando,
      hours: 31,
      genres: ['Metroidvania', 'Indie', 'Acción'],
      platform: 'Switch',
    ),
    g('Outer Wilds', GameStatus.pendiente, genres: ['Aventura']),
    g(
      'Death Stranding',
      GameStatus.abandonado,
      hours: 9,
      genres: ['Aventura'],
      platform: 'PlayStation 4',
      rating: 3,
    ),
    g('Viejo', GameStatus.terminado, hours: 5, finished: DateTime(2024, 5, 1)),
  ];

  test('totals and the finish rate count only worlds started', () {
    final i = Insights.of(games, const [], now);
    expect(i.worlds, 6);
    expect(i.stars, 3);
    expect(i.hours, 105);
    expect(i.finishRate, closeTo(3 / 5, 1e-9));
    expect(i.averageRating, closeTo(4, 1e-9));
    expect(i.longest?.title, 'Hades');
    expect(i.favorite?.title, 'Hades');
    expect(
      Insights.of(games.skip(1).toList(), const [], now).favorite?.title,
      'Celeste',
    );
    expect(i.statuses[GameStatus.pendiente], 1);
  });

  test('hours by genre: a world counts in each of its genres', () {
    final i = Insights.of(games, const [], now);
    expect(i.hoursByGenre.first, const Bar('Acción', 79));
    expect(
      i.hoursByGenre.map((b) => b.label),
      containsAll(['Indie', 'Roguelike', 'Metroidvania']),
    );
    expect(i.hoursByGenre.any((b) => b.label == 'Otros'), isFalse);
  });

  test('more than six genres fold into Otros', () {
    final many = [
      for (var k = 0; k < 9; k++)
        g('G$k', GameStatus.jugando, hours: 10.0 + k, genres: ['Genero$k']),
    ];
    final bars = Insights.of(many, const [], now).hoursByGenre;
    expect(bars, hasLength(7));
    expect(bars.last, const Bar('Otros', 10 + 11 + 12));
  });

  test(
    'stars per month: twelve months up to this one, older stars left out',
    () {
      final months = Insights.of(games, const [], now).starsByMonth;
      expect(months, hasLength(12));
      expect(months.first.label, '2025-12');
      expect(months.last, const Bar('2026-11', 1));
      expect(months.firstWhere((b) => b.label == '2026-09').value, 1);
      expect(months.fold(0.0, (s, b) => s + b.value), 2);
    },
  );

  test('platforms, and worlds without one', () {
    final p = Insights.of(games, const [], now).platforms;
    expect(p.first, const Bar('Switch', 2));
    expect(p.last.label, 'Sin plataforma');
  });

  test('Seron by source, from the ledger', () {
    final at = DateTime(2026, 11, 1);
    SeronEntry e(SeronSource s, int n) => SeronEntry(
      key: '${s.name}:$n',
      source: s,
      amount: n,
      title: 't',
      at: at,
    );
    final s = Insights.of(games, [
      e(SeronSource.horas, 300),
      e(SeronSource.estrella, 500),
      e(SeronSource.horas, 250),
    ], now).seronBySource;
    expect(s, [(SeronSource.horas, 550), (SeronSource.estrella, 500)]);
  });

  test('an empty library is all zeros, not errors', () {
    final i = Insights.of(const [], const [], now);
    expect(i.finishRate, 0);
    expect(i.averageRating, isNull);
    expect(i.longest, isNull);
    expect(i.hoursByGenre, isEmpty);
    expect(i.starsByMonth.every((b) => b.value == 0), isTrue);
  });

  test('opens at 2.000 Seron', () {
    expect(Insights.unlockedAt(1999), isFalse);
    expect(Insights.unlockedAt(2000), isTrue);
  });
}
