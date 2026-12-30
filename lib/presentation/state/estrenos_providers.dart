import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/game_search_service.dart' show GameNow;
import '../../data/remote/movie_search_service.dart' show MovieNow;
import '../../domain/ambiente/ambiente.dart';
import '../../domain/logic/estrenos.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_result.dart';
import 'ambiente_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
import 'read_awake.dart';
import 'search_providers.dart' show gameSearchServiceProvider;
import 'sky_providers.dart' show prefsRepositoryProvider;

const _cacheKey = 'estrenos';
const _seenKey = 'seen_library';

final _cacheRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_cacheKey),
);

final _seenRawProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_seenKey),
);

/// Release days the stores last gave, kept on this phone.
final releaseCacheProvider = Provider<ReleaseCache>(
  (ref) => ReleaseCache.parse(ref.watch(_cacheRawProvider).value),
);

/// The library ids of what isn't out yet; null until it's been read.
final notOutYetProvider = Provider<Set<String>?>((ref) {
  if (ref.watch(_cacheRawProvider).isLoading) return null;
  // At midnight, what comes out today is out.
  final today = ref.watch(todayProvider);
  return ref.watch(releaseCacheProvider).comingAfter(today);
});

/// What could be watched tonight: kept to see, and already out.
final tonightProvider = Provider<List<Movie>>((ref) {
  final notYet = ref.watch(notOutYetProvider) ?? const {};
  return [
    for (final m in ref.watch(moviesProvider).value ?? const <Movie>[])
      if (m.status == MovieStatus.porVer && !notYet.contains(m.id)) m,
  ];
});

/// What the Controller was waiting for and just came out, newest first.
final estrenosProvider = Provider<List<Estreno>>((ref) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  if (games == null || movies == null) return const [];
  // Read again at midnight: what comes out today shows today.
  ref.watch(todayProvider);
  return estrenos(
    games: games,
    movies: movies,
    cache: ref.watch(releaseCacheProvider),
    now: ref.watch(clockProvider)(),
  );
});

/// What's still to come of what the Controller waits for, by day.
final upcomingProvider = Provider<List<Upcoming>>((ref) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  if (games == null || movies == null) return const [];
  ref.watch(todayProvider);
  return upcoming(
    games: games,
    movies: movies,
    cache: ref.watch(releaseCacheProvider),
    now: ref.watch(clockProvider)(),
  );
});

/// Each ambiente's library shows its own: games in Tsuki, series in Sunny.
EstrenoKind estrenoKindOf(Ambiente a) =>
    a == Ambiente.sunny ? EstrenoKind.episode : EstrenoKind.game;

/// The current ambiente's releases.
final libraryEstrenosProvider = Provider<List<Estreno>>((ref) {
  final kind = estrenoKindOf(ref.watch(ambienteProvider));
  return [
    for (final e in ref.watch(estrenosProvider))
      if (e.kind == kind) e,
  ];
});

/// Something out that the Controller hasn't seen in Biblioteca yet: the
/// dot on its tab.
final libraryNewsProvider = Provider<bool>((ref) {
  final seen = ref.watch(_seenRawProvider);
  if (!seen.hasValue) return false;
  final keys = parseSeen(seen.value);
  return ref.watch(libraryEstrenosProvider).any((e) => !keys.contains(e.key));
});

/// Something out in the other ambiente, not seen yet: a small star on its
/// half of the switch.
final otherAmbienteNewsProvider = Provider<bool>((ref) {
  final seen = ref.watch(_seenRawProvider);
  if (!seen.hasValue) return false;
  final keys = parseSeen(seen.value);
  final kind = estrenoKindOf(ref.watch(ambienteProvider).other);
  return ref
      .watch(estrenosProvider)
      .any((e) => e.kind == kind && !keys.contains(e.key));
});

/// Biblioteca was opened: its releases are no longer news. Keys of what's
/// no longer out lately are dropped.
Future<void> markLibrarySeen(WidgetRef ref) async {
  final prefs = ref.read(prefsRepositoryProvider);
  final all = {for (final e in ref.read(estrenosProvider)) e.key};
  final seen = parseSeen(ref.read(_seenRawProvider).value)
    ..retainAll(all)
    ..addAll(ref.read(libraryEstrenosProvider).map((e) => e.key));
  await prefs.set(_seenKey, encodeSeen(seen));
}

/// Asks IGDB and TMDB, at most every 12 hours, when the awaited games come
/// out, what the followed series have aired and when the films waited for
/// open.
class EstrenosRefresher {
  EstrenosRefresher(this._ref);

  final Ref _ref;
  bool _running = false;

  /// At most this many of each, per round: the rest wait for the next.
  static const maxPerRound = 30;

  /// Asked this many at a time: a round is over in a few seconds, before
  /// the app is likely to be put away, without a crowd of requests.
  static const _together = 6;

  static Future<void> _each<T>(
    List<T> list,
    Future<void> Function(T) ask,
  ) async {
    for (var i = 0; i < list.length; i += _together) {
      await Future.wait(list.skip(i).take(_together).map(ask));
    }
  }

  Future<void> refreshIfStale() async {
    if (_running) return;
    _running = true;
    try {
      final now = _ref.read(clockProvider)();
      final prefs = _ref.read(prefsRepositoryProvider);
      final cache = ReleaseCache.parse(await prefs.watch(_cacheKey).first);
      if (!cache.isStale(now)) return;
      await _refresh(cache, now);
    } finally {
      _running = false;
    }
  }

  Future<void> _refresh(ReleaseCache cache, DateTime now) async {
    final games = await _ref.readAwake(gamesProvider.future);
    final movies = await _ref.readAwake(moviesProvider.future);
    final items = Map.of(cache.items);
    final asked = <String>{};
    var answered = 0;

    final awaited = cache.turnOf(
      games.where((g) => isAwaited(g, cache.forGame(g), now)),
      ReleaseCache.gameKey,
      most: maxPerRound,
    );
    final search = _ref.read(gameSearchServiceProvider);
    // Past what the phone keeps of each: that's how it was the last time,
    // up to a week ago, and it answers with no internet too.
    await _each(awaited, (g) async {
      asked.add(ReleaseCache.gameKey(g));
      try {
        final r =
            await (search is GameNow
                    ? (search as GameNow).gameNow(g.igdbId!)
                    : search.game(g.igdbId!))
                .timeout(const Duration(seconds: 15));
        answered++;
        final date = r?.releaseDate;
        if (date != null) {
          items[ReleaseCache.gameKey(g)] = ReleaseInfo(
            date: date,
            said: r!.said,
          );
        }
      } on Object {
        // Offline, or IGDB not set up: next round.
      }
    });

    final followed = cache.turnOf(
      movies.where(
        (m) => isFollowed(m) || isAwaitedFilm(m, cache.items[m.id], now),
      ),
      (m) => m.id,
      most: maxPerRound,
    );
    final tmdb = _ref.read(movieSearchServiceProvider);
    final details = <String, MovieResult>{};
    await _each(followed, (m) async {
      asked.add(m.id);
      try {
        final d =
            await (tmdb is MovieNow
                    ? (tmdb as MovieNow).movieNow(m.tmdbId!, series: m.isSeries)
                    : tmdb.movie(m.tmdbId!, series: m.isSeries))
                .timeout(const Duration(seconds: 15));
        answered++;
        if (d == null) return;
        final last = d.lastAired;
        items[m.id] = m.isSeries
            ? ReleaseInfo(
                date: last?.date,
                season: last?.season,
                episode: last?.episode,
                next: d.nextAir,
              )
            : ReleaseInfo(date: d.releaseDate);
        details[m.id] = d;
      } on Object {
        // Next round.
      }
    });

    // New episodes also grow the series' count.
    try {
      await _ref.read(movieActionsProvider).fillInAll(details);
    } on Object {
      // Next round.
    }

    // Their turn is taken, answered or not (one that never answers doesn't
    // hold the others back); offline, nobody's is.
    if (answered > 0) {
      for (final key in asked) {
        items[key] = (items[key] ?? const ReleaseInfo()).asked(now);
      }
    }
    // Only what's still in the library is kept.
    final keep = {
      for (final g in games) ReleaseCache.gameKey(g),
      for (final m in movies) m.id,
    };
    items.removeWhere((k, _) => !keep.contains(k));
    // Nothing to ask: nothing to keep, and the next start looks again.
    if (asked.isEmpty && items.length == cache.items.length) return;
    final next = ReleaseCache(
      items: items,
      // Nothing answered (offline): asked again on the next start.
      checkedAt: answered > 0 ? now : cache.checkedAt,
    );
    await _ref.read(prefsRepositoryProvider).set(_cacheKey, next.encode());
  }
}

final estrenosRefresherProvider = Provider<EstrenosRefresher>(
  EstrenosRefresher.new,
);
