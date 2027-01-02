import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database.dart';
import '../../data/repositories/drift_game_repository.dart';
import '../../data/repositories/memory_game_repository.dart';
import '../../domain/catalog/platform_family.dart';
import '../../domain/entities/camino.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/entities/rango.dart';
import '../../domain/entities/steam_game.dart';
import '../../domain/logic/steam_match.dart';
import '../../domain/logic/library_query.dart';
import '../../domain/logic/priority.dart';
import '../../domain/repositories/game_repository.dart';
import 'library_view_providers.dart' show tsukiPlayingOrderProvider;

/// The phone's SQLite database, shared by every repository. Never used on
/// the web preview.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// SQLite on the phone; on the web preview, a library in memory (the web
/// isn't a target, it's only for looking at the design).
final gameRepositoryProvider = Provider<GameRepository>((ref) {
  if (kIsWeb) {
    final repo = MemoryGameRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }
  return DriftGameRepository(ref.watch(databaseProvider));
});

/// The clock, so tests can pin "now".
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The day it is. What changes at midnight watches it: the app may stay open,
/// or asleep behind others, from one day to the next ([ProgressHost] turns
/// the page).
final todayProvider = Provider<DateTime>((ref) {
  final now = ref.watch(clockProvider)();
  return DateTime(now.year, now.month, now.day);
});

/// What the screen says turns over on its own, with no tap, on the hour:
/// the greeting at 5, 12 and 20 (morning, afternoon, night) and at
/// midnight (the small hours, and the streak's new "today"); "Para esta
/// noche" at 19 and through the night, as what's left of it shortens;
/// the moon and the sun's tone as they move.
///
/// The next hour on the clock after [now].
DateTime nextHourTurn(DateTime now) =>
    DateTime(now.year, now.month, now.day, now.hour + 1);

/// Which hour [now] is in: the same number all through it, another as soon
/// as the next one starts.
int hourTurnOf(DateTime now) =>
    ((now.year * 100 + now.month) * 100 + now.day) * 100 + now.hour;

/// Changes on the hour ([nextHourTurn]): whatever depends on
/// the time of day watches it, so an app left open from the afternoon
/// greets the night, and the streak's day ends at midnight. One timer
/// for the whole app, set for the next turn only; [HourTurn.check] looks
/// again at once (the app back from the background, where timers sleep
/// with the phone).
final hourTurnProvider = NotifierProvider<HourTurn, int>(HourTurn.new);

class HourTurn extends Notifier<int> {
  Timer? _timer;

  @override
  int build() {
    final now = ref.watch(clockProvider)();
    ref.onDispose(() => _timer?.cancel());
    _schedule(now);
    return hourTurnOf(now);
  }

  void _schedule(DateTime now) {
    _timer?.cancel();
    // A second past the turn: a timer early by a hair doesn't miss it.
    _timer = Timer(
      nextHourTurn(now).difference(now) + const Duration(seconds: 1),
      check,
    );
  }

  /// Looks at the clock now: a new stretch tells whoever watches.
  void check() {
    final now = ref.read(clockProvider)();
    final turn = hourTurnOf(now);
    if (turn != state) state = turn;
    _schedule(now);
  }
}

final gamesProvider = StreamProvider<List<Game>>(
  (ref) => ref.watch(gameRepositoryProvider).watchAll(),
);

final gameProvider = StreamProvider.family<Game?, String>(
  (ref, id) => ref.watch(gameRepositoryProvider).watch(id),
);

final libraryStatsProvider = Provider<LibraryStats>(
  (ref) => LibraryStats.of(ref.watch(gamesProvider).value ?? const []),
);

/// How long typing in a library's field rests before it's searched: short
/// enough not to be felt, long enough to skip the letters in between.
const searchPause = Duration(milliseconds: 120);

class LibraryQueryNotifier extends Notifier<LibraryQuery> {
  Timer? _typing;

  @override
  LibraryQuery build() {
    ref.onDispose(() => _typing?.cancel());
    return const LibraryQuery();
  }

  void setStatus(GameStatus? status) => state = state.copyWith(status: status);

  /// The words in the field, once typing pauses ([searchPause]). Cleared
  /// at once.
  void setSearch(String search) {
    _typing?.cancel();
    if (search.trim().isEmpty) {
      state = state.copyWith(search: search);
      return;
    }
    _typing = Timer(searchPause, () => state = state.copyWith(search: search));
  }

  /// What matches [search] and nothing else in the way: a genre, from its
  /// constellation in the sky.
  void showOnly(String search) {
    _typing?.cancel();
    state = LibraryQuery(search: search, sort: state.sort);
  }

  void setSort(LibrarySort sort) => state = state.copyWith(sort: sort);

  /// Every filter off: the words in the field and the order stay.
  void clearFilters() =>
      state = LibraryQuery(search: state.search, sort: state.sort);

  void setOwnedOnly(bool on) => state = state.copyWith(ownedOnly: on);

  /// The sheet's "Limpiar": the filters and the order, not the status.
  void clearNarrowing() => state = state.cleared;

  /// Ticks [genre] on, or off if it was.
  void toggleGenre(String genre) => state = state.copyWith(
    genres: state.genres.contains(genre)
        ? ({...state.genres}..remove(genre))
        : {...state.genres, genre},
  );

  /// Ticks [family] on, or off if it was.
  void toggleFamily(PlatformFamily family) => state = state.copyWith(
    families: state.families.contains(family)
        ? ({...state.families}..remove(family))
        : {...state.families, family},
  );

  /// Up to [hours] ahead; the one that's on, tapped, is taken off.
  void toggleMaxHours(int hours) =>
      state = state.copyWith(maxHours: state.maxHours == hours ? null : hours);
}

final libraryQueryProvider =
    NotifierProvider<LibraryQueryNotifier, LibraryQuery>(
      LibraryQueryNotifier.new,
    );

/// The genres and consoles in the library: what its filters offer. Worked
/// out when the library changes, not on each filter or letter.
final gameKindsProvider =
    Provider<({Set<String> genres, Set<PlatformFamily> families})>((ref) {
      final genres = <String>{};
      final families = <PlatformFamily>{};
      for (final g in ref.watch(gamesProvider).value ?? const <Game>[]) {
        genres.addAll(g.genres);
        if (PlatformFamily.of(g.platform ?? '') case final f?) families.add(f);
      }
      return (genres: genres, families: families);
    });

/// What the home screen shows under "Jugando ahora": every world being
/// played, in the Controller's own order, else the one played last first.
final nowPlayingListProvider = Provider<List<Game>>((ref) {
  final playing = [
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[])
      if (g.status == GameStatus.jugando) g,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return prioritized(
    playing,
    ref.watch(tsukiPlayingOrderProvider),
    inScope: (_) => true,
    idOf: (g) => g.id,
  );
});

/// The first of [nowPlayingListProvider].
final nowPlayingProvider = Provider<Game?>(
  (ref) => ref.watch(nowPlayingListProvider).firstOrNull,
);

/// [games] as the library lays them out under [query]: on its own order
/// (the most recent first), the worlds being played go in the Controller's
/// order, [playing].
List<Game> libraryOrder(
  LibraryQuery query,
  List<Game> games,
  List<String> playing, {
  Map<int, TimeToBeat> times = const {},
}) {
  final out = query.apply(games, times: times);
  if (query.sort != LibrarySort.recientes) return out;
  return prioritized(
    out,
    playing,
    inScope: (g) => g.status == GameStatus.jugando,
    idOf: (g) => g.id,
  );
}

/// Library actions, kept in one place so screens only call intentions.
class LibraryActions {
  LibraryActions(this._repo, this._now);

  final GameRepository _repo;
  final DateTime Function() _now;
  static final _rnd = math.Random();

  /// A short unique id: time + randomness, base 36.
  static String newId(DateTime now) =>
      '${now.microsecondsSinceEpoch.toRadixString(36)}${_rnd.nextInt(1 << 30).toRadixString(36)}';

  Future<Game> add({
    required String title,
    required GameStatus status,
    List<String> genres = const [],
    String? platform,
    double hours = 0,
  }) async {
    final now = _now();
    final game = Game(
      id: newId(now),
      title: title.trim(),
      status: status,
      genres: genres,
      platform: platform,
      hours: hours,
      progress: status == GameStatus.completo ? 100 : 0,
      addedAt: now,
      updatedAt: now,
      finishedAt: status.isStar ? now : null,
    );
    await _repo.save(game);
    await _arrived(game);
    return game;
  }

  /// Adds a game found in IGDB, with its cover and genres.
  Future<Game> addFromResult(
    GameResult result, {
    required GameStatus status,
    String? platform,
  }) => keep(previewOf(result, platform: platform), status);

  /// A world seen before it's kept (its page from IGDB, or one retired
  /// and still in sight), kept now in [status]: a fresh one, with only
  /// what it is (its name, cover, genres, platform).
  ///
  /// One kept a moment ago (a second touch before the library said so) is
  /// moved to [status], not kept twice.
  Future<Game> keep(Game seen, GameStatus status) => _inTurn(() async {
    final now = _now();
    final here = (await _repo.watchAll().first)
        .where((g) => _sameWorld(g, seen))
        .firstOrNull;
    if (here != null) {
      if (here.status == status) return here;
      final moved = here.withStatus(status, now);
      await _repo.save(moved);
      await _statusChanged(here.id, status, now);
      return moved;
    }
    final game = Game(
      id: newId(now),
      title: seen.title,
      status: status,
      genres: seen.genres,
      platform: seen.platform,
      progress: status == GameStatus.completo ? 100 : 0,
      coverUrl: seen.coverUrl,
      igdbId: seen.igdbId,
      addedAt: now,
      updatedAt: now,
      finishedAt: status.isStar ? now : null,
    );
    await _repo.save(game);
    await _arrived(game);
    return game;
  });

  /// Whether [kept] is the world [seen] is, as Buscar tells them: by its
  /// IGDB id, or by its name if it was added by hand.
  static bool _sameWorld(Game kept, Game seen) => kept.igdbId != null
      ? kept.igdbId == seen.igdbId
      : normalize(kept.title) == normalize(seen.title);

  /// Brings the worlds of a Steam library ([from]), saved together as one
  /// change. New ones come with their hours; those already here only gain
  /// what Steam knows better: that they're owned, and more hours than told.
  Future<({int added, int updated})> bring(Iterable<SteamGame> from) =>
      _inTurn(() async {
        final now = _now();
        final fresh = <Game>[], better = <Game>[];
        final shelf = SteamMatch(await _repo.watchAll().first);
        for (final s in from) {
          final r = s.result;
          if (r == null) continue;
          final here = shelf.of(s);
          if (here == null) {
            fresh.add(
              Game(
                id: newId(now),
                title: r.name,
                status: s.statusAt(now),
                genres: r.genres,
                platform: 'PC',
                hours: s.hours,
                coverUrl: r.coverUrl(),
                igdbId: r.id,
                addedAt: now,
                updatedAt: now,
                owned: true,
              ),
            );
          } else if (SteamMatch.improves(here, s)) {
            better.add(
              here.copyWith(
                owned: true,
                hours: math.max(here.hours, s.hours),
                updatedAt: now,
              ),
            );
          }
        }
        if (fresh.isEmpty && better.isEmpty) return (added: 0, updated: 0);
        await _repo.saveAll([...fresh, ...better]);
        await _repo.addEvents(fresh.map(_arrival));
        return (added: fresh.length, updated: better.length);
      });

  /// The status of [game], on the world as it's saved right now.
  Future<void> setStatus(Game game, GameStatus status) =>
      setStatusOf(game.id, status);

  /// Edits run one after another, so quick taps don't trip over each other.
  Future<void> _queue = Future.value();

  Future<T> _inTurn<T>(Future<T> Function() edit) {
    final next = _queue.then((_) => edit());
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// [change] applied to the world as it's saved right now (not as a
  /// screen last saw it): two fast "+1 h" make two hours, and a tap right
  /// after another doesn't undo it.
  /// [at]: when, if not now (a +1 tapped on the home-screen widget).
  Future<void> edit(
    String id,
    Game Function(Game current) change, {
    DateTime? at,
  }) => _inTurn(() async {
    final current = await _repo.watch(id).first;
    if (current == null) return;
    await _update(change(current), at: at);
  });

  /// The way through a world moved on, or rewritten, on the world as it's
  /// saved right now. Gives back how to undo it; null if nothing changed.
  Future<Future<void> Function()?> walk(
    String id,
    Camino? Function(Game current) change,
  ) => _inTurn(() async {
    final before = await _repo.watch(id).first;
    if (before == null) return null;
    final after = before.walked(change(before));
    if (after == before) return null;
    await _update(after);
    // Only what this changed, and only where it still stands.
    return () => edit(
      id,
      (g) => g.camino != after.camino
          ? g
          : g.copyWith(
              camino: before.camino,
              progress: g.progress == after.progress ? before.progress : null,
            ),
    );
  });

  /// How it's going in a world with no end, told again, on the world as it's
  /// saved right now. Gives back how to undo it; null if nothing changed.
  Future<Future<void> Function()?> tellRango(
    String id,
    Rango? Function(Game current) change,
  ) => _inTurn(() async {
    final before = await _repo.watch(id).first;
    if (before == null) return null;
    final after = before.copyWith(rango: change(before));
    if (after == before) return null;
    await _update(after);
    // Only where it still stands.
    return () => edit(
      id,
      (g) => g.rango != after.rango ? g : g.copyWith(rango: before.rango),
    );
  });

  /// The status, on the world as it's saved right now.
  Future<void> setStatusOf(String id, GameStatus status) => _inTurn(() async {
    final current = await _repo.watch(id).first;
    if (current == null) return;
    final now = _now();
    await _repo.save(current.withStatus(status, now));
    if (status != current.status) await _statusChanged(id, status, now);
  });

  /// Any other edit; stamps updatedAt. A new status goes in the journal.
  Future<void> update(Game game) => _inTurn(() => _update(game));

  Future<void> _update(Game game, {DateTime? at}) async {
    final now = at ?? _now();
    final before = await _repo.watch(game.id).first;
    await _repo.save(game.copyWith(updatedAt: now));
    if (before != null && before.status != game.status) {
      await _statusChanged(game.id, game.status, now);
    }
  }

  Future<void> _arrived(Game game) => _repo.addEvent(_arrival(game));

  static GameEvent _arrival(Game game) => GameEvent(
    gameId: game.id,
    kind: GameEventKind.added,
    status: game.status,
    at: game.addedAt,
  );

  Future<void> _statusChanged(String id, GameStatus status, DateTime at) =>
      _repo.addEvent(
        GameEvent(
          gameId: id,
          kind: GameEventKind.status,
          status: status,
          at: at,
        ),
      );

  /// A session that gave [id] [hours], ended [at]: into its journal and its
  /// hours. False if the world is no longer in the library: nothing is kept.
  Future<bool> addSession(
    String id,
    double hours,
    DateTime at, {
    String note = '',
  }) => _inTurn(
    () => _keepSession(
      GameEvent(
        gameId: id,
        kind: GameEventKind.session,
        text: GameEvent.sessionText(hours, note),
        at: at,
      ),
    ),
  );

  Future<bool> _keepSession(GameEvent session) async {
    if (!await _addHours(session.gameId, session.hours ?? 0)) return false;
    await _repo.addEvent(session);
    return true;
  }

  /// [by] more hours (or fewer) on the world as it's saved now. False if it's
  /// no longer there.
  Future<bool> _addHours(String id, double by) async {
    final current = await _repo.watch(id).first;
    if (current == null) return false;
    if (by == 0) return true;
    // To the minute, near enough: rounded to tenths, quarters of an hour
    // grew at every session, and one taken back left hours of its own.
    final hours = ((current.hours + by) * 100).round() / 100;
    await _update(current.copyWith(hours: hours.clamp(0, 99999).toDouble()));
    return true;
  }

  /// The world as it's saved right now; null if it's gone.
  Future<Game?> current(String id) => _repo.watch(id).first;

  /// The last session written in [id]'s journal: the one just put out.
  Future<GameEvent?> lastSession(String id) async =>
      (await _repo.watchEvents(id).first)
          .where((e) => e.kind == GameEventKind.session)
          .lastOrNull;

  /// Rewrites a session: its world's hours move by what changed.
  Future<void> editSession(
    GameEvent session, {
    required double hours,
    String note = '',
  }) => _inTurn(() async {
    final before = session.hours ?? 0;
    final text = GameEvent.sessionText(hours, note);
    if (text == session.text) return;
    await _repo.updateEvent(session.copyWith(text: text, editedAt: _now()));
    await _addHours(session.gameId, hours - before);
  });

  /// Takes a session away, and its hours with it.
  Future<void> deleteSession(GameEvent session) => _inTurn(() async {
    await _repo.deleteEvent(session.id!);
    await _addHours(session.gameId, -(session.hours ?? 0));
  });

  /// Puts a deleted session back, with its hours (the "Deshacer").
  Future<void> restoreSession(GameEvent session) =>
      _inTurn(() => _keepSession(session));

  /// Writes a review of [game] as it is now.
  Future<GameEvent> addReview(
    Game game, {
    required String text,
    double? rating,
  }) => _repo.addEvent(
    GameEvent(
      gameId: game.id,
      kind: GameEventKind.review,
      status: game.status,
      rating: rating,
      text: text.trim(),
      at: _now(),
    ),
  );

  /// A review of the world as it's saved right now (after any status change
  /// just made), and its stars become the world's rating. Text may be empty:
  /// then it's only the rating, given at that moment.
  Future<void> reviewNow(String id, {required String text, double? rating}) =>
      _inTurn(() async {
        final current = await _repo.watch(id).first;
        if (current == null) return;
        await addReview(current, text: text, rating: rating);
        if (rating != null && rating != current.rating) {
          await _update(current.copyWith(rating: rating));
        }
      });

  /// The world's rating, given on its ficha (null: taken back). Nothing goes
  /// in the journal: that's for what's written.
  Future<void> rate(String id, double? rating) =>
      edit(id, (g) => g.copyWith(rating: rating));

  /// Edits a review. If it's the newest one with stars, its stars are
  /// the world's rating again.
  Future<void> editReview(
    GameEvent review, {
    required String text,
    double? rating,
  }) => _inTurn(() async {
    await _repo.updateEvent(
      review.copyWith(
        text: text.trim(),
        rating: rating,
        editedAt: _now(),
        clearRating: rating == null,
      ),
    );
    if (rating == null) return;
    final events = await _repo.watchEvents(review.gameId).first;
    final newest = events.lastWhere(
      (e) => e.kind == GameEventKind.review && e.rating != null,
      orElse: () => review,
    );
    if (newest.id != review.id) return;
    final current = await _repo.watch(review.gameId).first;
    if (current != null && current.rating != rating) {
      await _update(current.copyWith(rating: rating));
    }
  });

  Future<void> deleteReview(GameEvent review) =>
      _inTurn(() => _repo.deleteEvent(review.id!));

  /// Puts a deleted review back (the "Deshacer").
  Future<GameEvent> restoreReview(GameEvent review) =>
      _inTurn(() => _repo.addEvent(review));

  /// After any edit still on its way: one that landed later would bring the
  /// world back.
  Future<void> delete(Game game) => _inTurn(() => _repo.delete(game.id));

  /// Restores a deleted game exactly as it was (the "Deshacer" after delete).
  Future<void> restore(Game game) => _inTurn(() => _repo.save(game));
}

final libraryActionsProvider = Provider<LibraryActions>(
  (ref) => LibraryActions(
    ref.watch(gameRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

/// A world's journal: its history and its reviews, oldest first.
final gameEventsProvider = StreamProvider.family<List<GameEvent>, String>(
  (ref, id) => ref.watch(gameRepositoryProvider).watchEvents(id),
);

/// A world from IGDB as its page shows it before it's kept: what it is,
/// not saved anywhere (its id only names the page's parts).
Game previewOf(GameResult result, {String? platform}) {
  final at = DateTime.fromMillisecondsSinceEpoch(0);
  return Game(
    id: 'igdb:${result.id}',
    title: result.name,
    status: GameStatus.pendiente,
    genres: result.genres,
    // On one platform only: that one, by IGDB's own name when known.
    platform:
        platform ??
        (result.platformNames.length == 1
            ? result.platformNames.single
            : result.platforms.length == 1
            ? result.platforms.single
            : null),
    coverUrl: result.coverUrl(),
    igdbId: result.id,
    addedAt: at,
    updatedAt: at,
  );
}
