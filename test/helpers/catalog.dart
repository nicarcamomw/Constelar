import 'package:constelar/data/remote/game_search_service.dart';
import 'package:constelar/data/remote/movie_search_service.dart';
import 'package:constelar/domain/catalog/platform_family.dart';
import 'package:constelar/domain/entities/game_filters.dart';
import 'package:constelar/domain/entities/game_result.dart';
import 'package:constelar/domain/sunny/movie_filters.dart';
import 'package:constelar/domain/sunny/movie_result.dart';

/// The day the catalogs below are asked on: nothing is celebrated.
final catalogDay = DateTime(2026, 5, 20, 21);

/// A catalog with enough in it for each question to have its own answer:
/// the demo's is so small that every row finds the same.
class RichMovies extends DemoMovieSearch {
  RichMovies();

  /// Nothing answers.
  var broken = false;

  /// Held back, what's asked waits for it.
  Future<void>? gate;
  final asked = <String>[];

  /// The titles [name] says: `week 3`, the third of the week's.
  Future<ResultPage<MovieResult>> _page(
    String name,
    int page, {
    bool? series,
    List<String> genres = const ['drama'],
    DateTime? Function(int i)? out,
  }) async {
    asked.add('$name p$page');
    await gate;
    if (broken) throw const SearchFailed('sin señal');
    return ResultPage(
      [
        for (var i = (page - 1) * 20; i < page * 20; i++)
          MovieResult(
            // The same title, the same id, whoever asks.
            id: name.hashCode.abs() % 1000000 * 100 + i,
            title: '$name $i',
            isSeries: series ?? i.isOdd,
            year: 2025,
            releaseDate: out?.call(i),
            rating: 80,
            backdrop: '/${name.hashCode.abs()}-$i.jpg',
            genres: genres,
            summary: 'Lo que pasa en $name $i. ' * 8,
          ),
      ],
      page: page,
      totalPages: 5,
    );
  }

  @override
  Future<ResultPage<MovieResult>> trending({bool? series, int page = 1}) =>
      _page(
        switch (series) {
          null => 'week',
          false => 'film',
          true => 'serie',
        },
        page,
        series: series,
      );

  @override
  Future<ResultPage<MovieResult>> browse(
    String query, {
    String? genre,
    bool? series,
    required MovieFilters filters,
    int page = 1,
  }) => switch (filters) {
    _ when filters.era == GameEra.upcoming => _page(
      'soon',
      page,
      series: series ?? false,
      genres: [genre ?? 'drama'],
      // Not in order, and the first already out.
      out: (i) => catalogDay.add(Duration(days: i == 0 ? -3 : 41 - i)),
    ),
    // What a service has is, first, what everybody's watching.
    _ when filters.streamers.isNotEmpty && page == 1 => () async {
      final week = await trending(series: series);
      final own = await _page(
        filters.streamers.first.name,
        1,
        series: series,
        genres: [genre ?? 'drama'],
      );
      return ResultPage(
        [...week.items.take(12), ...own.items],
        page: 1,
        totalPages: 5,
      );
    }(),
    _ when filters.cartoons => _page(
      'cartoon ${filters.sort?.name}',
      page,
      series: false,
      genres: const ['animacion'],
    ),
    _ => _page(
      '${genre ?? ''}${filters.toQuery()}',
      page,
      series: series,
      genres: [genre ?? 'drama'],
    ),
  };

  @override
  Future<List<MovieResult>> similar(int id, {bool series = false}) async =>
      (await _page('like $id', 1, series: series)).items;
}

/// The same for the worlds.
class RichGames extends DemoGameSearch {
  RichGames();

  Future<GamePage> _page(
    String name,
    int offset, {
    DateTime? out,
    Set<PlatformFamily> on = const {},
    bool short = false,
  }) async => GamePage([
    for (var i = offset; i < offset + 24; i++)
      GameResult(
        id: name.hashCode.abs() % 1000000 * 100 + i,
        name: '$name $i',
        year: 2026,
        releaseDate: out?.add(Duration(days: i)),
        rating: 80,
        platforms: on.contains(PlatformFamily.nintendo)
            ? const ['Switch']
            : const ['PC', 'PlayStation 5'],
        genres: const ['RPG'],
        timeToBeat: short ? const TimeToBeat(main: 2.5) : null,
      ),
  ], next: offset + 24);

  @override
  Future<List<GameResult>> trending() async => (await _page('year', 0)).results;

  @override
  Future<GamePage> browse(
    String query,
    GameFilters filters, {
    int offset = 0,
  }) => _page(
    filters.era == GameEra.upcoming ? 'soon' : '${filters.toQuery()}',
    offset,
    out: filters.era == GameEra.upcoming ? catalogDay : null,
    on: filters.families,
    short: filters.short,
  );

  @override
  Future<List<GameResult>> similar(int id) async =>
      (await _page('like $id', 0)).results;
}
