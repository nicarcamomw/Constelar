import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../navigation/hands_off.dart' show BigMoves;
import '../../data/remote/game_search_service.dart' show browseGames;
import '../../domain/ambiente/ambiente.dart';
import '../../domain/catalog/platform_family.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_filters.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/logic/surprise.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/movie_filters.dart';
import '../../domain/sunny/movie_result.dart';
import 'aside_providers.dart';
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

/// Which round of Explorar this is: pulled down, it goes on to the next,
/// and its rows with it, further into what they find (another page, another
/// favorite) instead of the very same titles again.
final exploreRoundProvider = NotifierProvider<ExploreRound, int>(
  ExploreRound.new,
);

class ExploreRound extends Notifier<int> {
  @override
  int build() => 0;

  void next() => state++;
}

/// [exploreUntilEnough] from where round [round] starts ([starts], in
/// turns); if there's nothing that far in, from the first.
Future<List<T>> exploreInRound<T, P>(
  int round,
  List<P> starts,
  Future<(List<T>, P?)> Function(P at) ask, {
  required Object Function(T) keyOf,
  required bool Function(T) isNew,
}) async {
  final at = round % starts.length;
  final came = await exploreUntilEnough(
    starts[at],
    ask,
    keyOf: keyOf,
    isNew: isNew,
  );
  if (at == 0 || came.any(isNew)) return came;
  return exploreUntilEnough(starts.first, ask, keyOf: keyOf, isNew: isNew);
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
      final came = await ask();
      // Not in the middle of the way to the tab.
      if (BigMoves.on) await BigMoves.over();
      return came;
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

/// The part of Sunny's Explorar shown: all of it, or only a kind.
enum SunnyLens {
  all,
  movies,
  series,

  /// The animated ones, films and series.
  cartoons;

  /// Only series, only films, or both.
  bool? get kind => switch (this) {
    movies => false,
    series => true,
    all || cartoons => null,
  };

  /// The genre all of it shares.
  String? get genre => this == cartoons ? 'animacion' : null;

  bool shows({required bool isSeries, required List<String> genres}) =>
      (kind == null || kind == isSeries) &&
      (genre == null || genres.contains(genre));
}

final sunnyLensProvider = NotifierProvider<SunnyLensNotifier, SunnyLens>(
  SunnyLensNotifier.new,
);

class SunnyLensNotifier extends Notifier<SunnyLens> {
  @override
  SunnyLens build() => SunnyLens.all;

  void set(SunnyLens lens) => state = lens;
}

/// The part of Tsuki's Explorar shown: one of the Controller's consoles, or
/// all of it (null).
final tsukiLensProvider = NotifierProvider<TsukiLensNotifier, PlatformFamily?>(
  TsukiLensNotifier.new,
);

class TsukiLensNotifier extends Notifier<PlatformFamily?> {
  @override
  PlatformFamily? build() {
    // Its console no longer among theirs: back to all.
    final all = ref.watch(exploreFamiliesProvider);
    final picked = _picked;
    return all.contains(picked) ? picked : null;
  }

  PlatformFamily? _picked;

  void set(PlatformFamily? lens) => state = _picked = lens;
}

/// One of Sunny's rows in Explorar: this week's ([trending]), what's like
/// title [like] (a TMDB id, a series when [series] says so), or what TMDB
/// finds with [filters] and [genre]; only movies or only series when
/// [series] says so.
@immutable
class SunnyShelf {
  const SunnyShelf({
    this.trending = false,
    this.series,
    this.filters = const MovieFilters(),
    this.genre,
    this.like,
    this.past = 0,
  });

  final bool trending;
  final bool? series;
  final MovieFilters filters;
  final String? genre;
  final int? like;

  /// How many of its pages are elsewhere already (in the ranking over it):
  /// it goes on from the next.
  final int past;

  @override
  bool operator ==(Object other) =>
      other is SunnyShelf &&
      other.trending == trending &&
      other.series == series &&
      other.filters == filters &&
      other.genre == genre &&
      other.like == like &&
      other.past == past;

  @override
  int get hashCode => Object.hash(trending, series, filters, genre, like, past);
}

/// The week's ranking: of all, or only of films or of series. The same
/// however many times Explorar is pulled down.
final sunnyRankingProvider = FutureProvider.family<List<MovieResult>, bool?>(
  (ref, series) => ref.read(exploreMissedProvider).heard(ref, () async {
    ref.watch(todayProvider);
    final tmdb = ref.watch(movieSearchServiceProvider);
    final page = await ref
        .read(exploreTurnsProvider)
        .take(() => tmdb.trending(series: series));
    return page.items;
  }),
  retry: noRetry,
);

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
    final aside = ref.read(asideProvider(Ambiente.sunny));
    final round = ref.watch(exploreRoundProvider);
    return turns.take(
      () => exploreInRound(
        round,
        [for (var p = 1; p <= 3; p++) p + shelf.past],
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
        isNew: (r) => !known(r) && !aside.has(r.id, series: r.isSeries),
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

/// This year's shining worlds, or the most played on [family]: the ranking.
/// The same however many times Explorar is pulled down.
final tsukiRankingProvider =
    FutureProvider.family<List<GameResult>, PlatformFamily?>(
      (ref, family) => ref.read(exploreMissedProvider).heard(
        ref,
        () async {
          // This year's: the very ones Buscar shows before typing, asked once.
          if (family == null) return ref.watch(trendingProvider.future);
          ref.watch(todayProvider);
          final igdb = ref.watch(gameSearchServiceProvider);
          return (await ref
                  .read(exploreTurnsProvider)
                  .take(() => browseGames(igdb, '', mostPlayedOn(family))))
              .results;
        },
        // This year's comes from Buscar's own.
        again: family == null ? () => ref.invalidate(trendingProvider) : null,
      ),
      retry: noRetry,
    );

/// What's played now on [family].
GameFilters mostPlayedOn(PlatformFamily family) => GameFilters(
  families: {family},
  era: GameEra.y2020s,
  sort: GameSort.popular,
);

/// What a row of Tsuki's Explorar holds: the worlds IGDB finds with
/// [filters].
final tsukiShelfProvider = FutureProvider.family<List<GameResult>, GameFilters>(
  (ref, filters) => ref.read(exploreMissedProvider).heard(ref, () async {
    ref.watch(todayProvider);
    final igdb = ref.watch(gameSearchServiceProvider);
    final known = ref.read(exploreKnownProvider).world;
    final aside = ref.read(asideProvider(Ambiente.tsuki));
    final round = ref.watch(exploreRoundProvider);
    return ref
        .read(exploreTurnsProvider)
        .take(
          () => exploreInRound(
            round,
            const [0, 24, 48],
            (at) async {
              final page = await browseGames(igdb, '', filters, offset: at);
              return (page.results, page.next);
            },
            keyOf: (r) => r.id,
            isNew: (r) => !known(r) && !aside.has(r.id),
          ),
        );
  }),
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
/// favorite joins at the end. [turn] goes on from the day's to the next.
T? likedOfDay<T>(
  Iterable<T> items,
  double? Function(T) rating,
  DateTime Function(T) at,
  DateTime day, {
  int turn = 0,
}) {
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
  return pool[(n + turn) % pool.length];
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
typedef LikedWorld = ({int igdbId, String title, String id, String? coverUrl});

final tsukiLikedProvider = Provider<LikedWorld?>((ref) => _likedWorld(ref, 0));

/// The same for Explorar, where each round starts from another.
final tsukiExploreLikedProvider = Provider<LikedWorld?>(
  (ref) => _likedWorld(ref, ref.watch(exploreRoundProvider)),
);

LikedWorld? _likedWorld(Ref ref, int turn) {
  final games = ref.watch(gamesProvider).value ?? const <Game>[];
  final best = likedOfDay(
    [
      for (final g in games)
        if (g.igdbId != null && g.status.isStar) g,
    ],
    (g) => g.rating,
    (g) => g.finishedAt ?? g.addedAt,
    ref.watch(todayProvider),
    turn: turn,
  );
  return best == null
      ? null
      : (
          igdbId: best.igdbId!,
          title: best.title,
          id: best.id,
          coverUrl: best.coverUrl,
        );
}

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
typedef LikedTitle = ({
  int tmdbId,
  bool series,
  String title,
  String id,
  String? poster,
  String? backdrop,
});

/// Of the ones a lens shows.
final sunnyLikedProvider = Provider.family<LikedTitle?, SunnyLens>((ref, lens) {
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  final best = likedOfDay(
    [
      for (final m in movies)
        if (m.tmdbId != null &&
            m.status.isSeen &&
            lens.shows(isSeries: m.isSeries, genres: m.genres))
          m,
    ],
    (m) => m.rating,
    (m) => m.seenAt ?? m.addedAt,
    ref.watch(todayProvider),
    turn: ref.watch(exploreRoundProvider),
  );
  return best == null
      ? null
      : (
          tmdbId: best.tmdbId!,
          series: best.isSeries,
          title: best.title,
          id: best.id,
          poster: best.poster,
          backdrop: best.backdrop,
        );
});

/// The genre most of what was seen shares.
final sunnyTopGenreProvider = Provider<String?>((ref) {
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  return topGenre([
    for (final m in movies)
      if (m.status.isSeen) m,
  ], (m) => m.genres.take(2).toList());
});

/// The consoles Tsuki's Explorar has a row for: the Controller's own, by
/// their library, the most used first. With none said yet, the great ones.
final exploreFamiliesProvider = Provider<List<PlatformFamily>>((ref) {
  // By name, so a world changing asks for nothing again.
  final names = ref.watch(_ownFamiliesProvider);
  return names.isEmpty
      ? const [
          PlatformFamily.nintendo,
          PlatformFamily.playstation,
          PlatformFamily.xbox,
          PlatformFamily.pc,
        ]
      : [for (final n in names.split(',')) PlatformFamily.values.byName(n)];
});

final _ownFamiliesProvider = Provider<String>(
  (ref) => ownFamilies([
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[])
      ?g.platform,
  ]).map((f) => f.name).join(','),
);

/// The families of [platforms] (each world's), the most repeated first, four
/// at most. The Steam Deck plays the PC's; the old consoles have a row of
/// their own already (the classics).
List<PlatformFamily> ownFamilies(Iterable<String> platforms) {
  final count = <PlatformFamily, int>{};
  for (final p in platforms) {
    final f = switch (PlatformFamily.of(p)) {
      PlatformFamily.steamDeck => PlatformFamily.pc,
      PlatformFamily.retro => null,
      final f => f,
    };
    if (f != null) count[f] = (count[f] ?? 0) + 1;
  }
  return (count.keys.toList()..sort((a, b) {
        final by = count[b]!.compareTo(count[a]!);
        return by != 0 ? by : a.index.compareTo(b.index);
      }))
      .take(4)
      .toList();
}

/// The luck behind "Sorpréndeme" (tests give one of their own).
final surpriseLuckProvider = Provider<math.Random>((_) => math.Random());

/// What Sunny's "Sorpréndeme" picks from: the best of the genres liked.
/// With a lens on, only of what it shows.
final sunnySurprisesProvider =
    Provider.family<Surprises<MovieResult>, SunnyLens>(
      (ref, lens) => Surprises(
        luck: ref.watch(surpriseLuckProvider),
        // The animated ones share their genre already: by luck alone.
        taste: () => lens.genre != null
            ? const {}
            : tasteOf(
                ref.read(moviesProvider).value ?? const <Movie>[],
                genres: (m) => m.genres,
                rating: (m) => m.rating,
                finished: (m) => m.status.isSeen,
                dropped: (m) => m.status == MovieStatus.abandonada,
              ),
        ask: (genre, page) async =>
            (await ref
                    .read(movieSearchServiceProvider)
                    .browse(
                      '',
                      genre: genre ?? lens.genre,
                      series: lens.kind,
                      filters: const MovieFilters(sort: GameSort.rating),
                      page: page + 1,
                    ))
                .items,
        keyOf: (r) => (r.id, r.isSeries),
        isNew: (r) =>
            ref.read(ownedMovieProvider)(r) == null &&
            !ref
                .read(asideProvider(Ambiente.sunny))
                .has(r.id, series: r.isSeries),
      ),
    );

/// Tsuki's.
final tsukiSurprisesProvider =
    Provider.family<Surprises<GameResult>, PlatformFamily?>(
      (ref, lens) => Surprises(
        luck: ref.watch(surpriseLuckProvider),
        taste: () => tasteOf(
          ref.read(gamesProvider).value ?? const <Game>[],
          genres: (g) => g.genres,
          rating: (g) => g.rating,
          finished: (g) => g.status.isStar,
          dropped: (g) => g.status == GameStatus.abandonado,
        ),
        ask: (genre, page) async => (await browseGames(
          ref.read(gameSearchServiceProvider),
          '',
          GameFilters(genre: genre, sort: GameSort.rating, families: {?lens}),
          offset: page * 24,
        )).results,
        keyOf: (r) => r.id,
        isNew: (r) =>
            ref.read(ownedWorldProvider)(r) == null &&
            !ref.read(asideProvider(Ambiente.tsuki)).has(r.id),
      ),
    );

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
