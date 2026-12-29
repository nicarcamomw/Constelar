import 'dart:async';
import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart' show browseGames;
import '../../domain/entities/game.dart';
import '../../domain/entities/game_filters.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_filters.dart';
import '../../domain/sunny/movie_result.dart';
import 'cloud_providers.dart' show syncControllerProvider;
import 'library_providers.dart' show gamesProvider, todayProvider;
import 'movie_providers.dart'
    show movieSearchServiceProvider, moviesProvider, ownedMovieProvider;
import 'my_streamers_providers.dart';
import 'search_providers.dart'
    show
        gameSearchServiceProvider,
        noRetry,
        ownedWorldProvider,
        trendingProvider;

/// What's already in the library, in each world: Explorar is for what
/// isn't.
typedef ExploreKnown = ({
  bool Function(GameResult) world,
  bool Function(MovieResult) title,
});

/// The library as Explorar last looked at it. Not the live one: a title
/// kept from a row stays where it is, with its mark, instead of going from
/// under the finger (or before its poster has flown back). The shell asks
/// to look [again] once the tab is left.
class ExploreKnownNotifier extends Notifier<ExploreKnown> {
  @override
  ExploreKnown build() {
    // Again once it has been read, and once the cloud's has landed.
    ref.watch(gamesProvider.select((a) => a.hasValue));
    ref.watch(moviesProvider.select((a) => a.hasValue));
    ref.watch(syncControllerProvider.select((s) => s.arriving));
    final world = ref.read(ownedWorldProvider);
    final title = ref.read(ownedMovieProvider);
    return (world: (r) => world(r) != null, title: (r) => title(r) != null);
  }

  void again() => ref.invalidateSelf();
}

final exploreKnownProvider =
    NotifierProvider<ExploreKnownNotifier, ExploreKnown>(
      ExploreKnownNotifier.new,
    );

/// How many titles to discover a row wants, and how many pages it asks for
/// at most to find them: with most of the first already in the library,
/// the row goes on to the next.
const _enough = 8, _pages = 3;

/// Asks page after page until [isNew] finds [_enough] (or there are no
/// more). [ask] gives a page's items and what to ask next, null at the
/// end. A later page that fails leaves what came before it.
Future<List<T>> exploreUntilEnough<T, P>(
  P first,
  Future<(List<T>, P?)> Function(P at) ask, {
  required Object Function(T) keyOf,
  required bool Function(T) isNew,
}) async {
  final out = <Object, T>{};
  P? at = first;
  for (var i = 0; i < _pages && at != null; i++) {
    final List<T> items;
    try {
      (items, at) = await ask(at);
    } on Object {
      if (i == 0) rethrow;
      break;
    }
    for (final x in items) {
      out.putIfAbsent(keyOf(x), () => x);
    }
    if (out.values.where(isNew).length >= _enough) break;
  }
  return out.values.toList();
}

/// The rows of Explorar that didn't come (no signal, the backend asleep):
/// left out of sight as long as they're missing, they're asked for again
/// each time the tab is left, instead of staying away until tomorrow.
class ExploreMissed {
  final _refs = <Ref, void Function()?>{};

  /// What [ask] gives; if it fails, [ref] is remembered, with what else is
  /// to be asked [again] for it.
  Future<T> heard<T>(
    Ref ref,
    Future<T> Function() ask, {
    void Function()? again,
  }) async {
    try {
      return await ask();
    } on Object {
      if (ref.mounted) _refs[ref] = again;
      rethrow;
    }
  }

  void askAgain() {
    final missed = {..._refs};
    _refs.clear();
    missed.forEach((ref, again) {
      // Asked anew since (another day): that one answers for itself.
      if (!ref.mounted) return;
      again?.call();
      ref.invalidateSelf();
    });
  }
}

final exploreMissedProvider = Provider<ExploreMissed>((_) => ExploreMissed());

/// Explorar's rows ask in turns, a few at a time and in the order they're
/// read: all at once (a dozen, each up to [_pages] pages), the ones in sight
/// waited behind the ones at the foot, and the services cut off the rest
/// for asking too much.
class ExploreTurns {
  ExploreTurns([this.most = 4]);

  /// How many ask at once.
  final int most;
  final _waiting = Queue<Completer<void>>();
  var _asking = 0;

  Future<T> take<T>(Future<T> Function() ask) async {
    if (_asking >= most) {
      final turn = Completer<void>();
      _waiting.add(turn);
      // Handed over by the one that ends: still counted as asking.
      await turn.future;
    } else {
      _asking++;
    }
    try {
      return await ask();
    } finally {
      if (_waiting.isEmpty) {
        _asking--;
      } else {
        _waiting.removeFirst().complete();
      }
    }
  }
}

final exploreTurnsProvider = Provider<ExploreTurns>((_) => ExploreTurns());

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

/// What a row of Sunny's Explorar holds. Asked once a day while the app
/// runs (Android may keep it alive for many): back on the tab, it's there.
final sunnyShelfProvider = FutureProvider.family<List<MovieResult>, SunnyShelf>(
  (ref, shelf) => ref.read(exploreMissedProvider).heard(ref, () async {
    ref.watch(todayProvider);
    final tmdb = ref.watch(movieSearchServiceProvider);
    final turns = ref.read(exploreTurnsProvider);
    if (shelf.like case final id?) {
      return turns.take(() => tmdb.similar(id, series: shelf.series ?? false));
    }
    final known = ref.read(exploreKnownProvider).title;
    return turns.take(
      () => exploreUntilEnough(
        1,
        (at) async {
          final page = shelf.trending
              ? await tmdb.trending(series: shelf.series, page: at)
              : await tmdb.browse(
                  '',
                  series: shelf.series,
                  genre: shelf.genre,
                  filters: shelf.filters,
                  page: at,
                );
          return (page.items, page.hasMore ? at + 1 : null);
        },
        keyOf: (r) => (r.id, r.isSeries),
        isNew: (r) => !known(r),
      ),
    );
  }),
  retry: noRetry,
);

/// The services that get a row of their own: the Controller's, or else
/// the country's biggest.
final exploreStreamersProvider = FutureProvider<List<Streamer>>(
  (ref) => ref.read(exploreMissedProvider).heard(ref, () async {
    final mine = ref.watch(myStreamersProvider);
    if (mine.isNotEmpty) return mine.take(3).toList();
    final all = await ref.watch(movieSearchServiceProvider).streamers();
    return all.take(3).toList();
  }),
  retry: noRetry,
);

/// What a row of Tsuki's Explorar holds: the worlds IGDB finds with
/// [filters], or this year's shining ones with none.
final tsukiShelfProvider =
    FutureProvider.family<List<GameResult>, GameFilters?>(
      (ref, filters) => ref.read(exploreMissedProvider).heard(
        ref,
        () async {
          // This year's: the very ones Buscar shows before typing, asked once.
          if (filters == null) return ref.watch(trendingProvider.future);
          ref.watch(todayProvider);
          final igdb = ref.watch(gameSearchServiceProvider);
          final known = ref.read(exploreKnownProvider).world;
          return ref
              .read(exploreTurnsProvider)
              .take(
                () => exploreUntilEnough(
                  0,
                  (at) async {
                    final page = await browseGames(
                      igdb,
                      '',
                      filters,
                      offset: at,
                    );
                    return (page.results, page.next);
                  },
                  keyOf: (r) => r.id,
                  isNew: (r) => !known(r),
                ),
              );
        },
        // This year's comes from Buscar's own.
        again: filters == null ? () => ref.invalidate(trendingProvider) : null,
      ),
      retry: noRetry,
    );

/// Worlds like world [igdbId], as IGDB sees them: Explorar's "Porque te
/// gustó" row.
final tsukiSimilarShelfProvider = FutureProvider.family<List<GameResult>, int>(
  (ref, id) => ref.read(exploreMissedProvider).heard(ref, () async {
    final igdb = ref.watch(gameSearchServiceProvider);
    final like = await ref
        .read(exploreTurnsProvider)
        .take(() => igdb.similar(id));
    return [
      for (final g in like)
        if (g.id != id) g,
    ];
  }),
  retry: noRetry,
);

/// What "Porque te gustó" starts from on [day]: the ones most liked take
/// turns, a day each. Those of four and a half stars or more, if there are
/// a few; else those of four. In the order they came ([at]), so a new
/// favorite joins at the end.
T? likedOfDay<T>(
  Iterable<T> items,
  double? Function(T) rating,
  DateTime Function(T) at,
  DateTime day,
) {
  List<T> from(double least) => [
    for (final x in items)
      if ((rating(x) ?? 0) >= least) x,
  ];
  var pool = from(4.5);
  if (pool.length < 3) pool = from(4);
  if (pool.isEmpty) return null;
  pool.sort((a, b) => at(a).compareTo(at(b)));
  // Days by the calendar: one more each midnight, whatever the clocks do.
  final n =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return pool[n % pool.length];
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

/// The world Tsuki's "Porque te gustó" row starts from: today's among the
/// stars most liked, known to IGDB. Its own record: a change elsewhere in the library
/// doesn't ask the row again.
final tsukiLikedProvider = Provider<({int igdbId, String title})?>((ref) {
  final games = ref.watch(gamesProvider).value ?? const <Game>[];
  final best = likedOfDay(
    [
      for (final g in games)
        if (g.igdbId != null && g.status.isStar) g,
    ],
    (g) => g.rating,
    (g) => g.finishedAt ?? g.addedAt,
    ref.watch(todayProvider),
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

/// The title Sunny's "Porque te gustó" row starts from: today's among the
/// most liked of what was seen, known to TMDB.
final sunnyLikedProvider = Provider<({int tmdbId, bool series, String title})?>(
  (ref) {
    final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
    final best = likedOfDay(
      [
        for (final m in movies)
          if (m.tmdbId != null && m.status.isSeen) m,
      ],
      (m) => m.rating,
      (m) => m.seenAt ?? m.addedAt,
      ref.watch(todayProvider),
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
