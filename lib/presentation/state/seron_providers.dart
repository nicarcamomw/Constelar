import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/drift_seron_repository.dart';
import '../../data/repositories/memory_seron_repository.dart';
import '../../domain/entities/game.dart';
import '../../domain/logic/month_sky.dart';
import '../../domain/logic/racha.dart';
import '../../domain/logic/seron.dart';
import '../../domain/progress/avatar_frame.dart';
import '../../domain/repositories/prefs_repository.dart';
import '../../domain/repositories/seron_repository.dart';
import '../../domain/sunny/movie.dart';
import '../../domain/sunny/solen.dart';
import '../../domain/usurpadores/requirement.dart';
import '../../domain/usurpadores/usurpador.dart';
import '../../domain/usurpadores/usurpador_catalog.dart';
import 'library_providers.dart';
import 'movie_providers.dart' show moviesProvider;
import 'sky_providers.dart' show prefsRepositoryProvider;

final seronRepositoryProvider = Provider<SeronRepository>((ref) {
  if (kIsWeb) {
    final repo = MemorySeronRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftSeronRepository(ref.watch(databaseProvider));
});

final trophyRepositoryProvider = Provider<TrophyRepository>((ref) {
  if (kIsWeb) {
    final repo = MemoryTrophyRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftTrophyRepository(ref.watch(databaseProvider));
});

/// The whole ledger, Seron and Solen, newest first.
final seronLedgerProvider = StreamProvider<List<SeronEntry>>(
  (ref) => ref.watch(seronRepositoryProvider).watchEntries(),
);

/// The whole ledger, Seron and Solen, newest first: Profile's record of
/// where the light came from.
final lightEntriesProvider = Provider<AsyncValue<List<SeronEntry>>>(
  (ref) => ref.watch(seronLedgerProvider),
);

/// Tsuki's ledger: Seron only, newest first.
final seronEntriesProvider = Provider<AsyncValue<List<SeronEntry>>>(
  (ref) => ref
      .watch(seronLedgerProvider)
      .whenData(
        (all) => [
          for (final e in all)
            if (!e.source.isSolen) e,
        ],
      ),
);

/// Sunny's ledger: Solen only, newest first.
final solenEntriesProvider = Provider<AsyncValue<List<SeronEntry>>>(
  (ref) => ref
      .watch(seronLedgerProvider)
      .whenData(
        (all) => [
          for (final e in all)
            if (e.source.isSolen) e,
        ],
      ),
);

/// Total Solen, as [seronTotalProvider] does for Seron.
final solenTotalProvider = Provider<int>((ref) {
  final ledger = (ref.watch(solenEntriesProvider).value ?? const []).fold(
    0,
    (sum, e) => sum + e.amount,
  );
  final library = SolenRules.of(ref.watch(moviesProvider).value ?? const []);
  return ledger > library ? ledger : library;
});

/// Sunny's own level: the same curve as Tsuki's, counted in Solen.
final solenStandingProvider = Provider<SeronStanding>(
  (ref) => SeronStanding(ref.watch(solenTotalProvider)),
);

/// Total Seron: the ledger's. While the ledger catches up with a change, the
/// library's own worth stands in, so the number never dips.
final seronTotalProvider = Provider<int>((ref) {
  final ledger = (ref.watch(seronEntriesProvider).value ?? const []).fold(
    0,
    (sum, e) => sum + e.amount,
  );
  final library = SeronRules.of(ref.watch(gamesProvider).value ?? const []);
  return ledger > library ? ledger : library;
});

final seronStandingProvider = Provider<SeronStanding>(
  (ref) => SeronStanding(ref.watch(seronTotalProvider)),
);

/// What Usurpadores can ask of the Controller right now; null while either
/// library loads.
final controllerProgressProvider = Provider<ControllerProgress?>((ref) {
  final games = ref.watch(gamesProvider).value;
  final movies = ref.watch(moviesProvider).value;
  if (games == null || movies == null) return null;
  return ControllerProgress(
    seron: ref.watch(seronTotalProvider),
    games: games,
    solen: ref.watch(solenTotalProvider),
    movies: movies,
  );
});

final earnedTrophiesProvider = StreamProvider<List<EarnedTrophy>>(
  (ref) => ref.watch(trophyRepositoryProvider).watchAll(),
);

/// Earned trophies by Usurpador id; empty while loading.
final earnedByIdProvider = Provider<Map<String, EarnedTrophy>>(
  (ref) => {
    for (final t
        in ref.watch(earnedTrophiesProvider).value ?? const <EarnedTrophy>[])
      t.id: t,
  },
);

/// The Usurpadores whose requirements now hold but who aren't in the trophy
/// case yet. Empty while anything loads.
final trophiesDueProvider = Provider<List<Usurpador>>((ref) {
  final progress = ref.watch(controllerProgressProvider);
  final earned = ref.watch(earnedTrophiesProvider).value;
  if (progress == null || earned == null) return const [];
  final ids = {for (final t in earned) t.id};
  return [
    for (final u in UsurpadorCatalog.all)
      if (!ids.contains(u.id) && u.isEarnable(progress)) u,
  ];
});

/// The next trophy waiting for its "trofeo ganado" reveal. One this version
/// doesn't know (earned in a newer one, on another phone of the same
/// account) waits for the update without holding up the rest.
final pendingRevealProvider = Provider<Usurpador?>((ref) {
  for (final t
      in ref.watch(earnedTrophiesProvider).value ?? const <EarnedTrophy>[]) {
    if (t.seenAt != null) continue;
    final u = UsurpadorCatalog.byId(t.id);
    if (u != null) return u;
  }
  return null;
});

const _avatarKey = 'avatar';

final _chosenAvatarProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_avatarKey),
);

/// Everything the avatar is drawn from has come from the phone (its face,
/// the one chosen, its frame): read before the first frame, so Inicio's
/// header doesn't open on the placeholder and swap it a moment later.
final avatarReadyProvider = FutureProvider<void>((ref) async {
  await Future.wait<Object?>([
    ref.watch(earnedTrophiesProvider.future),
    ref.watch(_chosenAvatarProvider.future),
    ref.watch(_chosenFrameProvider.future),
  ]);
});

/// The Usurpador on the Controller's avatar: the one they chose, if earned;
/// otherwise the last one earned.
final avatarUsurpadorProvider = Provider<Usurpador?>((ref) {
  final earned =
      ref.watch(earnedTrophiesProvider).value ?? const <EarnedTrophy>[];
  final chosen = ref.watch(_chosenAvatarProvider).value;
  if (chosen != null && earned.any((t) => t.id == chosen)) {
    final u = UsurpadorCatalog.byId(chosen);
    if (u != null) return u;
  }
  for (final t in earned.reversed) {
    final u = UsurpadorCatalog.byId(t.id);
    if (u != null) return u;
  }
  return null;
});

class AvatarActions {
  AvatarActions(this._prefs, this._earned);

  final PrefsRepository _prefs;
  final Map<String, EarnedTrophy> Function() _earned;

  /// Wears [id]'s face as the avatar, if that Usurpador has been earned.
  Future<bool> wear(String id) async {
    if (!_earned().containsKey(id)) return false;
    await _prefs.set(_avatarKey, id);
    return true;
  }
}

final avatarActionsProvider = Provider<AvatarActions>(
  (ref) => AvatarActions(
    ref.watch(prefsRepositoryProvider),
    () => ref.read(earnedByIdProvider),
  ),
);

const _frameKey = 'avatar_frame';

final _chosenFrameProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(_frameKey),
);

/// The frame around the avatar: the one chosen, if the rank allows it.
final avatarFrameProvider = Provider<AvatarFrame>((ref) {
  final chosen = AvatarFrame.byName(ref.watch(_chosenFrameProvider).value);
  return chosen.unlockedBy(ref.watch(seronStandingProvider).rank)
      ? chosen
      : AvatarFrame.luz;
});

class FrameActions {
  FrameActions(this._prefs, this._rank);

  final PrefsRepository _prefs;
  final Rank Function() _rank;

  /// Wears [frame], if the Controller's rank has opened it.
  Future<bool> wear(AvatarFrame frame) async {
    if (!frame.unlockedBy(_rank())) return false;
    await _prefs.set(_frameKey, frame.name);
    return true;
  }
}

final frameActionsProvider = Provider<FrameActions>(
  (ref) => FrameActions(
    ref.watch(prefsRepositoryProvider),
    () => ref.read(seronStandingProvider).rank,
  ),
);

/// The current streak, from the whole ledger: a day in Tsuki or in Sunny
/// keeps it lit.
final rachaProvider = Provider<Racha>((ref) {
  final ledger = ref.watch(seronLedgerProvider).value;
  final games = ref.watch(gamesProvider).value;
  // With only half of it read, a day could count that shouldn't, and what a
  // milestone pays is never taken back.
  if (ledger == null || games == null) return Racha.none;
  return Racha.of(
    ledger,
    games,
    ref.watch(todayProvider),
    days: ref.watch(progressDaysProvider),
  );
});

/// What each world brought when it came, for all that tells it apart from
/// what was done after: read once. Null until the ledger and the library
/// have come.
final arrivalsProvider = Provider<ArrivalFilter?>((ref) {
  final ledger = ref.watch(seronLedgerProvider).value;
  final games = ref.watch(gamesProvider).value;
  if (ledger == null || games == null) return null;
  return ArrivalFilter.of(games, ledger);
});

/// The ledger read once for its days with progress, for all that asks:
/// the streak, the year's ring, the notices' usual hour. Null until the
/// ledger and the library have come.
final progressDaysProvider = Provider<ProgressDays?>((ref) {
  final ledger = ref.watch(seronLedgerProvider).value;
  final games = ref.watch(gamesProvider).value;
  if (ledger == null || games == null) return null;
  return ProgressDays.of(ledger, games, arrivals: ref.watch(arrivalsProvider));
});

/// This month's stars around the avatar, in each world: worlds finished
/// in Tsuki, movies and series seen in Sunny. A new month starts empty at
/// its first midnight.
final monthSkyProvider =
    Provider<({List<MonthStar> tsuki, List<MonthStar> sunny})>((ref) {
      ref.watch(hourTurnProvider);
      final ledger = ref.watch(seronLedgerProvider).value ?? const [];
      final games = ref.watch(gamesProvider).value ?? const [];
      final now = ref.watch(clockProvider)();
      return (
        tsuki: MonthSky.of(
          ledger,
          games,
          now,
          sunny: false,
          arrivals: ref.watch(arrivalsProvider),
        ),
        sunny: MonthSky.of(ledger, games, now, sunny: true),
      );
    });

/// How the avatar's light follows the streak: sparks once today counts,
/// dimmer on a night that still doesn't.
final avatarMoodProvider = Provider<AvatarMood>((ref) {
  ref.watch(hourTurnProvider);
  return avatarMood(ref.watch(rachaProvider), ref.watch(clockProvider)());
});

/// The last day the streak's chip was seen catching fire: it does once a
/// day, the first time it's on screen with today counting.
const rachaLitSeenKey = 'racha_encendida_vista';

/// Read before the first frame (main), so a lit chip never blinks.
final rachaLitSeenProvider = StreamProvider<String?>(
  (ref) => ref.watch(prefsRepositoryProvider).watch(rachaLitSeenKey),
);

/// What lit today, one spark per work: empty while today doesn't count.
final rachaSparksProvider = Provider.autoDispose<List<RachaSpark>>((ref) {
  final ledger = ref.watch(seronLedgerProvider).value;
  final games = ref.watch(gamesProvider).value;
  if (ledger == null || games == null) return const [];
  return Racha.sparksOf(ledger, games, ref.watch(todayProvider));
});

/// What could still light today, one of each world: the world crossed
/// most lately, and the series being watched with episodes left.
typedef RachaKindling = ({Game? world, Movie? series});

extension RachaKindlingAny on RachaKindling {
  bool get hasAny => world != null || series != null;
}

final rachaKindlingProvider = Provider.autoDispose<RachaKindling>(
  (ref) => kindlingOf(
    ref.watch(gamesProvider).value ?? const <Game>[],
    ref.watch(moviesProvider).value ?? const <Movie>[],
  ),
);

/// Keeps the ledger and the trophy case in step with the library. The app
/// watches it once, above every screen.
final progressKeeperProvider = Provider<void>((ref) {
  final seron = ref.watch(seronRepositoryProvider);
  final trophies = ref.watch(trophyRepositoryProvider);
  final now = ref.watch(clockProvider);

  // One write at a time, in order.
  var queue = Future<void>.value();
  void run(Future<void> Function() job) {
    queue = queue.then((_) => job()).catchError((Object e, StackTrace s) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: e,
          stack: s,
          library: 'constelar',
          context: ErrorDescription('keeping Seron'),
        ),
      );
    });
  }

  // The whole library as it's first read; after that, only the worlds and
  // titles a change touched: what the rest is owed is already in the
  // ledger, and the ledger never takes back (a +1 needn't ask about every
  // title in the cinema).
  ref.listen(gamesProvider, (before, next) {
    final games = next.value;
    if (games != null) {
      final changed = changedSince(before?.value, games, (g) => g.id);
      run(() => seron.credit(SeronRules.creditsForAll(changed, now())));
    }
  }, fireImmediately: true);

  // Sunny: what each movie and series is owed, in Solen.
  ref.listen(moviesProvider, (before, next) {
    final movies = next.value;
    if (movies != null) {
      final changed = changedSince(before?.value, movies, (m) => m.id);
      run(() => seron.credit(SolenRules.creditsForAll(changed, now())));
    }
  }, fireImmediately: true);

  // Streak milestones: each pays once per streak (the ledger's key).
  ref.listen(rachaProvider, (_, racha) {
    final due = racha.credits(now());
    if (due.isNotEmpty) run(() => seron.credit(due));
  }, fireImmediately: true);

  ref.listen(trophiesDueProvider, (_, due) {
    if (due.isEmpty) return;
    run(() async {
      final at = now();
      for (final u in due) {
        await trophies.earn(u.id, at);
      }
    });
  }, fireImmediately: true);
});

/// What in [next] is new or different from [before] (by [idOf]); all of it
/// with nothing before.
List<T> changedSince<T>(
  List<T>? before,
  List<T> next,
  String Function(T) idOf,
) {
  if (before == null) return next;
  if (identical(before, next)) return const [];
  final was = {for (final x in before) idOf(x): x};
  return [
    for (final x in next)
      if (was[idOf(x)] != x) x,
  ];
}
