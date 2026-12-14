import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ambiente/ambiente.dart';
import '../../domain/logic/estrenos.dart';
import 'ambiente_providers.dart';
import 'library_providers.dart';
import 'movie_providers.dart';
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
final otherAmbienteNewsProvider = Provider<bool>(
  (ref) => ref.watch(otherAmbienteNewsCountProvider) > 0,
);

/// How many releases of the other ambiente wait unseen.
final otherAmbienteNewsCountProvider = Provider<int>((ref) {
  final seen = ref.watch(_seenRawProvider);
  if (!seen.hasValue) return 0;
  final keys = parseSeen(seen.value);
  final kind = estrenoKindOf(ref.watch(ambienteProvider).other);
  return ref
      .watch(estrenosProvider)
      .where((e) => e.kind == kind && !keys.contains(e.key))
      .length;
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
/// out and what the followed series have aired.
class EstrenosRefresher {
  EstrenosRefresher(this._ref);

  final Ref _ref;
  bool _running = false;

  /// At most this many of each, per round: the rest wait for the next.
  static const maxPerRound = 30;

  Future<void> refreshIfStale() async {
    if (_running) return;
    final now = _ref.read(clockProvider)();
    final prefs = _ref.read(prefsRepositoryProvider);
    final cache = ReleaseCache.parse(await prefs.watch(_cacheKey).first);
    if (!cache.isStale(now)) return;
    _running = true;
    try {
      await _refresh(cache, now);
    } finally {
      _running = false;
    }
  }

  Future<void> _refresh(ReleaseCache cache, DateTime now) async {
    final games = await _ref.read(gamesProvider.future);
    final movies = await _ref.read(moviesProvider.future);
    final items = Map.of(cache.items);
    var asked = 0, answered = 0;

    final awaited = [
      for (final g in games)
        if (isAwaited(g, cache.forGame(g), now)) g,
    ].take(maxPerRound);
    final search = _ref.read(gameSearchServiceProvider);
    for (final g in awaited) {
      asked++;
      try {
        final r = await search
            .game(g.igdbId!)
            .timeout(const Duration(seconds: 15));
        answered++;
        final date = r?.releaseDate;
        if (date != null) {
          items[ReleaseCache.gameKey(g)] = ReleaseInfo(date: date);
        }
      } on Object {
        // Offline, or IGDB not set up: next round.
      }
    }

    final followed = movies.where(isFollowed).take(maxPerRound);
    final tmdb = _ref.read(movieSearchServiceProvider);
    for (final m in followed) {
      asked++;
      try {
        final d = await tmdb
            .movie(m.tmdbId!, series: true)
            .timeout(const Duration(seconds: 15));
        answered++;
        if (d == null) continue;
        final last = d.lastAired;
        items[m.id] = ReleaseInfo(
          date: last?.date,
          season: last?.season,
          episode: last?.episode,
          next: d.nextAir,
        );
        // New episodes also grow the series' count.
        await _ref.read(movieActionsProvider).fillIn(m, d);
      } on Object {
        // Next round.
      }
    }

    // Only what's still in the library is kept.
    final keep = {
      for (final g in games) ReleaseCache.gameKey(g),
      for (final m in movies) m.id,
    };
    items.removeWhere((k, _) => !keep.contains(k));
    // Nothing to ask: nothing to keep, and the next start looks again.
    if (asked == 0 && items.length == cache.items.length) return;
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
