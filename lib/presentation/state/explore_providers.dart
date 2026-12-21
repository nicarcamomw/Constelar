import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart' show browseGames;
import '../../domain/entities/game_filters.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/sunny/movie_filters.dart';
import '../../domain/sunny/movie_result.dart';
import 'movie_providers.dart' show movieSearchServiceProvider;
import 'my_streamers_providers.dart';
import 'search_providers.dart'
    show gameSearchServiceProvider, noRetry, trendingProvider;

/// One of Sunny's rows in Explorar: this week's ([trending]) or what TMDB
/// finds with [filters]; only movies or only series when [series] says so.
typedef SunnyShelf = ({bool trending, bool? series, MovieFilters filters});

/// What a row of Sunny's Explorar holds. Asked once while the app runs:
/// back on the tab, it's there.
final sunnyShelfProvider = FutureProvider.family<List<MovieResult>, SunnyShelf>(
  (ref, shelf) async {
    final tmdb = ref.watch(movieSearchServiceProvider);
    final page = shelf.trending
        ? await tmdb.trending(series: shelf.series)
        : await tmdb.browse('', series: shelf.series, filters: shelf.filters);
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
