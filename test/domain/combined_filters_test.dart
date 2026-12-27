import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/domain/entities/game.dart';
import 'package:constelar/domain/entities/game_filters.dart' show GameEra;
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/logic/library_query.dart';
import 'package:constelar/domain/sunny/movie.dart';
import 'package:constelar/domain/sunny/movie_query.dart';
import 'package:flutter_test/flutter_test.dart';

final _at = DateTime(2026, 12);

Game _game(
  int id, {
  List<String> genres = const [],
  String? platform,
  double hours = 0,
}) => Game(
  id: '$id',
  title: 'G$id',
  status: GameStatus.pendiente,
  genres: genres,
  platform: platform,
  hours: hours,
  igdbId: id,
  addedAt: _at,
  updatedAt: _at,
);

Movie _movie(
  String id, {
  List<String> genres = const [],
  int? runtime,
  int? year,
  MovieStatus status = MovieStatus.porVer,
}) => Movie(
  id: id,
  title: id,
  status: status,
  genres: genres,
  runtime: runtime,
  year: year,
  addedAt: _at,
  updatedAt: _at,
);

void main() {
  test('games: genre, console and time left add up', () {
    final games = [
      _game(1, genres: ['Terror'], platform: 'PlayStation 5'),
      _game(2, genres: ['Terror'], platform: 'Switch'),
      _game(3, genres: ['RPG'], platform: 'PlayStation 4'),
      // Long, but most of it is behind.
      _game(4, genres: ['Terror'], platform: 'PlayStation 4', hours: 50),
      // Nobody said how long it takes.
      _game(5, genres: ['Terror'], platform: 'PlayStation 5'),
    ];
    const times = {
      1: TimeToBeat(main: 8, count: 3),
      2: TimeToBeat(main: 8, count: 3),
      3: TimeToBeat(main: 8, count: 3),
      4: TimeToBeat(main: 55, count: 3),
    };
    Set<String> ids(LibraryQuery q) => {
      for (final g in q.apply(games, times: times)) g.id,
    };
    expect(ids(const LibraryQuery(genres: {'Terror', 'RPG'})), hasLength(5));
    expect(ids(const LibraryQuery(families: {PlatformFamily.playstation})), {
      '1',
      '3',
      '4',
      '5',
    });
    const all = LibraryQuery(
      genres: {'Terror'},
      families: {PlatformFamily.playstation},
      maxHours: 10,
    );
    expect(ids(all), {'1', '4'});
    expect(all.narrowing, 3);
    expect(all.needsTimes, isTrue);
    expect(all.cleared.narrowing, 0);
    expect(all.copyWith(search: 'x').maxHours, 10);
    expect(all.copyWith(maxHours: null).maxHours, isNull);
  });

  test('movies: "horror, under two hours, not seen" is one question', () {
    final movies = [
      _movie('a', genres: ['terror'], runtime: 95, year: 1996),
      _movie('b', genres: ['terror'], runtime: 140, year: 1996),
      _movie('c', genres: ['comedia'], runtime: 95, year: 1996),
      _movie(
        'd',
        genres: ['terror'],
        runtime: 95,
        year: 2018,
        status: MovieStatus.vista,
      ),
      _movie('e', genres: ['terror'], year: 2018),
      _movie('f', genres: ['terror'], runtime: 120, year: 2018),
    ];
    Set<String> ids(MovieQuery q) => {for (final m in q.apply(movies)) m.id};
    const q = MovieQuery(
      status: MovieStatus.porVer,
      genres: {'terror'},
      maxMinutes: 120,
    );
    expect(ids(q), {'a', 'f'});
    expect(ids(q.copyWith(era: GameEra.y1990s)), {'a'});
    expect(q.copyWith(era: GameEra.y1990s).narrowing, 3);
    expect(q.cleared.status, MovieStatus.porVer);
    expect(q.cleared.narrowing, 0);
  });
}
