import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../data/remote/game_search_service.dart';
import '../../../data/remote/movie_search_service.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../../domain/logic/library_query.dart' show normalize;
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/game/game_visuals.dart';
import '../search/result_sheet.dart';
import '../sunny/movies/movie_sheets.dart';
import '../sunny/movies/movie_visuals.dart';

/// One title of the Madriguera's web: a game, or a movie or series. The web
/// itself (how it grows, moves and is explored) doesn't know which.
sealed class BurrowTitle {
  const BurrowTitle();

  /// Its own in the whole web: a movie and a series may share a number.
  String get id;
  String get name;
  int? get year;

  /// 0..100.
  num? get rating;
  String? get cover;
  List<String> genres(AppLocalizations l);

  /// Everything known of it, to keep it from there.
  Future<void> showSheet(BuildContext context);
}

class BurrowGame extends BurrowTitle {
  const BurrowGame(this.result);
  final GameResult result;

  @override
  String get id => '${result.id}';
  @override
  String get name => result.name;
  @override
  int? get year => result.year;
  @override
  num? get rating => result.rating;
  @override
  String? get cover => result.coverUrl();
  @override
  List<String> genres(AppLocalizations l) => [
    for (final g in result.genres) l.genre(g),
  ];
  @override
  Future<void> showSheet(BuildContext context) =>
      showResultSheet(context, result, similar: false);
}

class BurrowMovie extends BurrowTitle {
  const BurrowMovie(this.result);
  final MovieResult result;

  @override
  String get id => Movie.idFor(result.id, series: result.isSeries);
  @override
  String get name => result.title;
  @override
  int? get year => result.year;
  @override
  num? get rating => result.rating;
  @override
  String? get cover => result.posterUrl;
  @override
  List<String> genres(AppLocalizations l) => [
    for (final g in result.genres) movieGenreName(l, g),
  ];
  @override
  Future<void> showSheet(BuildContext context) =>
      showMovieSheet(context, result);
}

/// A title of the web that's in the library: how it wears its status, and
/// where its ficha is.
class BurrowOwned {
  BurrowOwned.game(Game g)
    : route = '/juego/${g.id}',
      icon = g.status.icon,
      color = g.status.color,
      status = ((l) => l.status(g.status));

  BurrowOwned.movie(Movie m)
    : route = '/pelicula/${Uri.encodeComponent(m.id)}',
      icon = m.status.icon,
      color = m.status.color,
      status = ((l) => m.status.label(l, series: m.isSeries));

  final String route;
  final IconData icon;
  final Color color;
  final String Function(AppLocalizations l) status;
}

/// Where the web's titles come from: IGDB's similar games, or TMDB's
/// recommendations.
abstract class BurrowSource {
  const BurrowSource();

  Ambiente get ambiente;

  /// The title a library one without its number is, looked up by its name;
  /// null if it isn't found.
  Future<BurrowTitle?> find(String name);
  Future<List<BurrowTitle>> similar(BurrowTitle title);

  /// Asks ahead, quietly, so the next tap is instant.
  Future<void> prefetch(Iterable<BurrowTitle> titles);
}

class GameBurrow extends BurrowSource {
  const GameBurrow(this._api);
  final GameSearchService _api;

  @override
  Ambiente get ambiente => Ambiente.tsuki;

  @override
  Future<BurrowTitle?> find(String name) async {
    final found = await _api.search(name);
    final wanted = normalize(name);
    final match =
        found.where((r) => normalize(r.name) == wanted).firstOrNull ??
        found.firstOrNull;
    return match == null ? null : BurrowGame(match);
  }

  @override
  Future<List<BurrowTitle>> similar(BurrowTitle title) async => [
    for (final r in await _api.similar((title as BurrowGame).result.id))
      BurrowGame(r),
  ];

  @override
  Future<void> prefetch(Iterable<BurrowTitle> titles) => _api.prefetchSimilar([
    for (final t in titles) (t as BurrowGame).result.id,
  ]);
}

class MovieBurrow extends BurrowSource {
  const MovieBurrow(this._api, {this.series, this.year});
  final MovieSearchService _api;

  /// What the title looked up by name is (see [find]): many share theirs.
  final bool? series;
  final int? year;

  @override
  Ambiente get ambiente => Ambiente.sunny;

  @override
  Future<BurrowTitle?> find(String name) async {
    final found = (await _api.search(name, series: series)).items;
    final wanted = normalize(name);
    final named = [
      for (final r in found)
        if (normalize(r.title) == wanted) r,
    ];
    final match =
        named.where((r) => r.year == year).firstOrNull ??
        named.firstOrNull ??
        found.firstOrNull;
    return match == null ? null : BurrowMovie(match);
  }

  @override
  Future<List<BurrowTitle>> similar(BurrowTitle title) async {
    final r = (title as BurrowMovie).result;
    return [
      for (final s in await _api.similar(r.id, series: r.isSeries))
        BurrowMovie(s),
    ];
  }

  /// Each is asked once and remembered: asking is enough.
  @override
  Future<void> prefetch(Iterable<BurrowTitle> titles) => Future.wait([
    for (final t in titles) similar(t).then((_) {}, onError: (Object _) {}),
  ]);
}

/// The colors of the web, in its ambiente's palette.
class BurrowInk {
  BurrowInk.of(BuildContext context) : this._(AmbientPalette.of(context));
  BurrowInk.forAmbiente(Ambiente a) : this._(AmbientPalette.forAmbiente(a));
  BurrowInk._(AmbientPalette p)
    : focus = p.secondary,
      expanded = p.accent,
      background = p.background,
      deep = p.deep,
      raised = p.raised;

  final Color focus;
  final Color expanded;
  final Color background;
  final Color deep;
  final Color raised;

  static const trail = AppColors.terminado;
  static const idle = AppColors.lunaDim;
  static const dead = AppColors.lunaFaint;
  static const warning = Color(0xFFFFB86B);
}
