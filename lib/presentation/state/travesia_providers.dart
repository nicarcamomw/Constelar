import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/travesia_repositories.dart';
import '../../domain/ambiente/ambiente.dart';
import '../../domain/entities/game.dart';
import '../../domain/repositories/travesia_repository.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/travesias/season_travesias.dart';
import '../../domain/travesias/sunny_travesias.dart';
import '../../domain/travesias/travesia.dart';
import 'cloud_providers.dart' show syncControllerProvider;
import 'estrenos_providers.dart' show notOutYetProvider;
import 'library_providers.dart';
import 'movie_providers.dart' show moviesProvider;
import 'seron_providers.dart';

final travesiaRepositoryProvider = Provider<TravesiaRepository>((ref) {
  if (kIsWeb) {
    final repo = MemoryTravesiaRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftTravesiaRepository(ref.watch(databaseProvider));
});

/// Every Travesía, newest period first; null while loading.
final travesiasProvider = StreamProvider<List<Travesia>>(
  (ref) => ref.watch(travesiaRepositoryProvider).watchAll(),
);

/// A world's Travesías on now, by how long they last. The festivity's
/// ([season]) is empty most of the year.
typedef LiveTravesias = ({
  List<Travesia> season,
  List<Travesia> week,
  List<Travesia> month,
});

/// A world's Travesías of this week, this month and the festivity there may
/// be (empty until planned).
final liveTravesiasProvider = Provider.family<LiveTravesias, Ambiente>((
  ref,
  ambiente,
) {
  ref.watch(todayProvider); // Again when the day changes.
  final now = ref.watch(clockProvider)();
  final all = ref.watch(travesiasProvider).value ?? const <Travesia>[];
  final sunny = ambiente == Ambiente.sunny;
  final week = TravesiaPeriod.week(now).keyIn(sunny: sunny),
      month = TravesiaPeriod.month(now).keyIn(sunny: sunny);
  final season = TravesiaPeriod.season(now)?.keyIn(sunny: sunny);
  return (
    season: [
      if (season != null)
        for (final t in all)
          if (t.id.startsWith('$season:')) t,
    ],
    week: [
      for (final t in all)
        if (t.id.startsWith('$week:')) t,
    ],
    month: [
      for (final t in all)
        if (t.id.startsWith('$month:')) t,
    ],
  );
});

/// How far a Travesía (by id) has come. Each on its own: the ones long
/// gone aren't counted again at every change (only those on now are asked
/// for), Tsuki's don't move with a movie nor Sunny's with a world, and a
/// card is only drawn again when its number does.
final travesiaProgressProvider = Provider.autoDispose.family<int, String>((
  ref,
  id,
) {
  final t = ref.watch(
    travesiasProvider.select(
      (all) => all.value?.where((t) => t.id == id).firstOrNull,
    ),
  );
  if (t == null) return 0;
  return t.isSunny
      ? SunnyProgress.of(
          t,
          ref.watch(solenEntriesProvider).value ?? const [],
          ref.watch(moviesProvider).value ?? const [],
        )
      : TravesiaProgress.of(
          t,
          ref.watch(seronEntriesProvider).value ?? const [],
          ref.watch(gamesProvider).value ?? const [],
          arrivals: ref.watch(arrivalsProvider),
        );
});

/// The cloud's library is landing on this phone: the ledger may be here and
/// its worlds not yet, and what they brought would pass for travel done.
final _arrivingProvider = Provider<bool>(
  (ref) => ref.watch(syncControllerProvider.select((s) => s.arriving)),
);

/// The plans this week, month and festivity still need; empty while anything loads.
/// Sunny's come once there's something in its library.
final travesiasToPlanProvider = Provider<List<Travesia>>((ref) {
  final all = ref.watch(travesiasProvider).value;
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value ?? const <Movie>[];
  if (all == null || games == null) return const [];
  // The cloud's may be on their way, with the ones before that set these.
  if (ref.watch(_arrivingProvider)) return const [];
  // Nothing asked that only what isn't out yet could cross.
  final notYet = ref.watch(notOutYetProvider);
  if (notYet == null) return const [];
  final outGames = [
    for (final g in games)
      if (g.status != GameStatus.pendiente || !notYet.contains(g.id)) g,
  ];
  final outMovies = [
    for (final m in movies)
      if (m.status != MovieStatus.porVer || !notYet.contains(m.id)) m,
  ];
  ref.watch(todayProvider); // Again when the day changes.
  final now = ref.watch(clockProvider)();
  return [
    for (final p in [
      ?TravesiaPeriod.season(now),
      TravesiaPeriod.week(now),
      TravesiaPeriod.month(now),
    ])
      for (final sunny in [false, if (movies.isNotEmpty) true])
        if (!all.any((t) => t.id.startsWith('${p.keyIn(sunny: sunny)}:')))
          ...p.span == TravesiaSpan.temporada
              ? SeasonPlanner.plan(p, outGames, sunny: sunny)
              : sunny
              ? SunnyPlanner.plan(p, outMovies, all)
              : TravesiaPlanner.plan(p, outGames, all),
  ];
});

/// Live Travesías whose progress has reached their target but aren't marked
/// done yet. Empty until the ledger has loaded.
final travesiasDueProvider = Provider<List<Travesia>>((ref) {
  if (!ref.watch(seronEntriesProvider).hasValue) return const [];
  if (ref.watch(_arrivingProvider)) return const [];
  ref.watch(todayProvider); // Again when the day changes.
  final now = ref.watch(clockProvider)();
  return [
    for (final a in Ambiente.values)
      if (ref.watch(liveTravesiasProvider(a)) case (
        :final season,
        :final week,
        :final month,
      ))
        for (final t in [...season, ...week, ...month])
          if (!t.isDone &&
              t.isLive(now) &&
              ref.watch(travesiaProgressProvider(t.id)) >= t.target)
            t,
  ];
});

/// The next completed Travesía waiting for its "cumplida" notice.
final pendingTravesiaNoticeProvider = Provider<Travesia?>((ref) {
  for (final t in ref.watch(travesiasProvider).value ?? const <Travesia>[]) {
    if (t.isDone && t.seenAt == null) return t;
  }
  return null;
});

/// Plans each period's Travesías and pays the ones completed. Watched once,
/// above every screen.
final travesiaKeeperProvider = Provider<void>((ref) {
  final repo = ref.watch(travesiaRepositoryProvider);
  final seron = ref.watch(seronRepositoryProvider);
  final now = ref.watch(clockProvider);

  var queue = Future<void>.value();
  void run(Future<void> Function() job) {
    queue = queue.then((_) => job()).catchError((Object e, StackTrace s) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: s,
          library: 'constelar',
          context: ErrorDescription('keeping Travesías'),
        ),
      );
    });
  }

  ref.listen(travesiasToPlanProvider, (_, plan) {
    if (plan.isNotEmpty) run(() => repo.addAll(plan));
  }, fireImmediately: true);

  ref.listen(travesiasDueProvider, (_, due) {
    if (due.isEmpty) return;
    run(() async {
      final at = now();
      // The Seron first: if marking it done failed, the ledger's key still
      // keeps it from paying twice.
      await seron.credit([for (final t in due) t.credit(at)]);
      for (final t in due) {
        await repo.complete(t.id, at);
      }
    });
  }, fireImmediately: true);
});
