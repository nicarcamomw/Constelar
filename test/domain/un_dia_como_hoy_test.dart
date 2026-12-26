import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/logic/un_dia_como_hoy.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 26);
  Game game(
    String id,
    DateTime finished, {
    double? rating,
    DateTime? added,
    GameStatus status = GameStatus.terminado,
  }) => Game(
    id: id,
    title: id,
    status: status,
    rating: rating,
    finishedAt: finished,
    addedAt: added ?? DateTime(2020),
    updatedAt: finished,
  );
  Movie movie(String id, List<DateTime> viewings) => Movie(
    id: id,
    title: id,
    status: MovieStatus.vista,
    viewings: viewings,
    addedAt: DateTime(2020),
    updatedAt: DateTime(2020),
  );

  test('this date in earlier years, the nearest and best loved first', () {
    final told = UnDiaComoHoy.worlds([
      game('dos', DateTime(2024, 12, 26, 23, 50)),
      game('uno', DateTime(2025, 12, 26, 0, 5), rating: 3),
      game('mejor', DateTime(2025, 12, 26, 12), rating: 5),
      game('hoy', DateTime(2026, 12, 26, 9)),
      game('ayer', DateTime(2025, 12, 25, 23, 59)),
      game('cuatro', DateTime(2022, 12, 26)),
      game('ya no', DateTime(2025, 12, 26), status: GameStatus.jugando),
    ], today);
    expect(told.map((m) => (m.title, m.years)), [
      ('mejor', 1),
      ('uno', 1),
      ('dos', 2),
    ]);
  });

  test('a work seen again on the same date is told once', () {
    final told = UnDiaComoHoy.works([
      movie('Chihiro', [
        DateTime(2023, 12, 26, 20),
        DateTime(2025, 12, 26, 20),
      ]),
      movie('Alien', [DateTime(2025, 10, 1)]),
    ], today);
    expect(told.single.title, 'Chihiro');
    expect(told.single.years, 1);
  });

  test('a library brought in one day is not a memory; one or two are', () {
    final at = DateTime(2025, 12, 26, 10);
    List<Game> brought(int n) => [
      for (var i = 0; i < n; i++) game('g$i', at, added: at),
    ];
    expect(UnDiaComoHoy.worlds(brought(4), today), isEmpty);
    expect(UnDiaComoHoy.worlds(brought(2), today), hasLength(2));
    // Finished that same day after coming: that one was lived.
    expect(
      UnDiaComoHoy.worlds([
        ...brought(9),
        game('vivido', at.add(const Duration(hours: 5)), added: at),
      ], today).single.title,
      'vivido',
    );
  });

  test('February 29th, on the 28th when the year has none', () {
    final leap = [game('bisiesto', DateTime(2024, 2, 29))];
    expect(UnDiaComoHoy.worlds(leap, DateTime(2026, 2, 28)), hasLength(1));
    expect(UnDiaComoHoy.worlds(leap, DateTime(2028, 2, 28)), isEmpty);
    expect(UnDiaComoHoy.worlds(leap, DateTime(2028, 2, 29)), hasLength(1));
  });
}
