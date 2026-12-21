import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart' show browseGames;
import '../../domain/entities/game.dart';
import '../../domain/entities/game_filters.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_filters.dart';
import '../../domain/sunny/movie_result.dart';
import 'library_providers.dart' show gamesProvider;
import 'movie_providers.dart' show movieSearchServiceProvider, moviesProvider;
import 'my_streamers_providers.dart';
import 'search_providers.dart'
    show gameSearchServiceProvider, noRetry, trendingProvider;

/// One of Sunny's rows in Explorar: this week's ([trending]), what's like
/// title [like] (a TMDB id, a series when [series] says so), or what TMDB
/// finds with [filters] and [genre]; only movies or only series when
/// [series] says so.
typedef SunnyShelf = ({
  bool trending,
  bool? series,
  MovieFilters filters,
  String? genre,
  int? like,
});

/// What a row of Sunny's Explorar holds. Asked once while the app runs:
/// back on the tab, it's there.
final sunnyShelfProvider = FutureProvider.family<List<MovieResult>, SunnyShelf>(
  (ref, shelf) async {
    final tmdb = ref.watch(movieSearchServiceProvider);
    if (shelf.like case final id?) {
      return tmdb.similar(id, series: shelf.series ?? false);
    }
    final page = shelf.trending
        ? await tmdb.trending(series: shelf.series)
        : await tmdb.browse(
            '',
            series: shelf.series,
            genre: shelf.genre,
            filters: shelf.filters,
          );
    return page.items;
  },
  retry: noRetry,
);

/// The services that get a row of their own: the Controller's, or else
/// the country's biggest.
final exploreStreamersProvider = FutureProvider<List<Streamer>>((ref) async {
  final mine = ref.watch(myStreamersProvider);
  if (mine.isNotEmpty) return mine.take(3).toList();
  final all = await ref.watch(movieSearchServiceProvider).streamers();
  return all.take(3).toList();
}, retry: noRetry);

/// What a row of Tsuki's Explorar holds: the worlds IGDB finds with
/// [filters], or this year's shining ones with none.
final tsukiShelfProvider =
    FutureProvider.family<List<GameResult>, GameFilters?>((ref, filters) async {
      // This year's: the very ones Buscar shows before typing, asked once.
      if (filters == null) return ref.watch(trendingProvider.future);
      final igdb = ref.watch(gameSearchServiceProvider);
      return (await browseGames(igdb, '', filters)).results;
    }, retry: noRetry);

/// Worlds like world [igdbId], as IGDB sees them: Explorar's "Porque te
/// gustó" row.
final tsukiSimilarShelfProvider = FutureProvider.family<List<GameResult>, int>(
  (ref, id) async => [
    for (final g in await ref.watch(gameSearchServiceProvider).similar(id))
      if (g.id != id) g,
  ],
  retry: noRetry,
);

/// The best rated of [items] (four stars or more), the latest among
/// equals: what a "Porque te gustó" row starts from.
T? bestLiked<T>(
  Iterable<T> items,
  double? Function(T) rating,
  DateTime Function(T) at,
) {
  T? best;
  for (final x in items) {
    final r = rating(x);
    if (r == null || r < 4) continue;
    if (best == null) {
      best = x;
      continue;
    }
    final b = rating(best)!;
    if (r > b || (r == b && at(x).isAfter(at(best)))) best = x;
  }
  return best;
}

/// The genre most of [items] share, if at least three do.
String? topGenre<T>(Iterable<T> items, List<String> Function(T) genres) {
  final count = <String, int>{};
  for (final x in items) {
    for (final g in genres(x)) {
      count[g] = (count[g] ?? 0) + 1;
    }
  }
  String? top;
  var most = 2;
  count.forEach((g, n) {
    if (n > most) {
      most = n;
      top = g;
    }
  });
  return top;
}

/// The world Tsuki's "Porque te gustó" row starts from: the best rated
/// star, known to IGDB. Its own record: a change elsewhere in the library
/// doesn't ask the row again.
final tsukiLikedProvider = Provider<({int igdbId, String title})?>((ref) {
  final games = ref.watch(gamesProvider).value ?? const <Game>[];
  final best = bestLiked(
    [
      for (final g in games)
        if (g.igdbId != null && g.status.isStar) g,
    ],
    (g) => g.rating,
    (g) => g.finishedAt ?? g.updatedAt,
  );
  return best == null ? null : (igdbId: best.igdbId!, title: best.title);
});

/// The constellation (genre) most of the worlds crossed share.
final tsukiTopGenreProvider = Provider<String?>((ref) {
  final games = ref.watch(gamesProvider).value ?? const <Game>[];
  return topGenre([
    for (final g in games)
      if (g.status != GameStatus.pendiente) g,
  ], (g) => g.genres.take(2).toList());
});

/// The title Sunny's "Porque te gustó" row starts from: the best rated of
/// what was seen, known to TMDB.
final sunnyLikedProvider = Provider<({int tmdbId, bool series, String title})?>(
  (ref) {
    final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
    final best = bestLiked(
      [
        for (final m in movies)
          if (m.tmdbId != null && m.status.isSeen) m,
      ],
      (m) => m.rating,
      (m) => m.seenAt ?? m.updatedAt,
    );
    return best == null
        ? null
        : (tmdbId: best.tmdbId!, series: best.isSeries, title: best.title);
  },
);

/// The genre most of what was seen shares.
final sunnyTopGenreProvider = Provider<String?>((ref) {
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  return topGenre([
    for (final m in movies)
      if (m.status.isSeen) m,
  ], (m) => m.genres.take(2).toList());
});

/// A scene of world [igdbId] (its first screenshot), for a featured card:
/// asked once per world while the app runs.
final tsukiSceneProvider = FutureProvider.family<String?, int>((ref, id) async {
  final game = await ref.watch(gameSearchServiceProvider).game(id);
  final shots = game?.screenshots ?? const <String>[];
  if (shots.isEmpty) return null;
  return GameResult.screenshotUrl(shots.first, size: 't_720p');
}, retry: noRetry);

/// Whether Explorar has been seen since the app opened. From then on a
/// new one (the other world's, after a change) asks for its rows at once,
/// so it's built with them while out of sight, not when gone to.
final exploreSeenProvider = NotifierProvider<ExploreSeen, bool>(
  ExploreSeen.new,
);

class ExploreSeen extends Notifier<bool> {
  @override
  bool build() => false;

  void see() {
    if (!state) state = true;
  }
}
