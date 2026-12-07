import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database.dart';
import '../../data/repositories/drift_game_repository.dart';
import '../../data/repositories/memory_game_repository.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
import '../../domain/entities/game_result.dart';
import '../../domain/logic/library_query.dart';
import '../../domain/repositories/game_repository.dart';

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

final gamesProvider = StreamProvider<List<Game>>(
  (ref) => ref.watch(gameRepositoryProvider).watchAll(),
);

final gameProvider = StreamProvider.family<Game?, String>(
  (ref, id) => ref.watch(gameRepositoryProvider).watch(id),
);

final libraryStatsProvider = Provider<LibraryStats>(
  (ref) => LibraryStats.of(ref.watch(gamesProvider).value ?? const []),
);

class LibraryQueryNotifier extends Notifier<LibraryQuery> {
  @override
  LibraryQuery build() => const LibraryQuery();

  void setStatus(GameStatus? status) => state = state.copyWith(status: status);
  void setSearch(String search) => state = state.copyWith(search: search);
  void setSort(LibrarySort sort) => state = state.copyWith(sort: sort);
  void setOwnedOnly(bool on) => state = state.copyWith(ownedOnly: on);
}

final libraryQueryProvider =
    NotifierProvider<LibraryQueryNotifier, LibraryQuery>(
      LibraryQueryNotifier.new,
    );

/// The games the library shows right now, or null while loading.
final visibleGamesProvider = Provider<List<Game>?>((ref) {
  final games = ref.watch(gamesProvider).value;
  if (games == null) return null;
  return ref.watch(libraryQueryProvider).apply(games);
});

/// What the home screen shows under "Jugando ahora": the game played last.
final nowPlayingProvider = Provider<Game?>((ref) {
  final playing = [
    for (final g in ref.watch(gamesProvider).value ?? const <Game>[])
      if (g.status == GameStatus.jugando) g,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return playing.firstOrNull;
});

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
  }) async {
    final now = _now();
    final game = Game(
      id: newId(now),
      title: result.name,
      status: status,
      genres: result.genres,
      platform:
          platform ??
          (result.platforms.length == 1 ? result.platforms.single : null),
      progress: status == GameStatus.completo ? 100 : 0,
      coverUrl: result.coverUrl(),
      igdbId: result.id,
      addedAt: now,
      updatedAt: now,
      finishedAt: status.isStar ? now : null,
    );
    await _repo.save(game);
    await _arrived(game);
    return game;
  }

  Future<void> setStatus(Game game, GameStatus status) async {
    final now = _now();
    await _repo.save(game.withStatus(status, now));
    if (status != game.status) await _statusChanged(game.id, status, now);
  }

  /// Edits run one after another, so quick taps don't trip over each other.
  Future<void> _queue = Future.value();

  Future<void> _inTurn(Future<void> Function() edit) {
    final next = _queue.then((_) => edit());
    _queue = next.catchError((Object _) {});
    return next;
  }

  /// [change] applied to the world as it's saved right now (not as a
  /// screen last saw it): two fast "+1 h" make two hours, and a tap right
  /// after another doesn't undo it.
  Future<void> edit(String id, Game Function(Game current) change) =>
      _inTurn(() async {
        final current = await _repo.watch(id).first;
        if (current == null) return;
        await _update(change(current));
      });

  /// The status, on the world as it's saved right now.
  Future<void> setStatusOf(String id, GameStatus status) => _inTurn(() async {
    final current = await _repo.watch(id).first;
    if (current != null) await setStatus(current, status);
  });

  /// Any other edit; stamps updatedAt. A new status goes in the journal.
  Future<void> update(Game game) => _inTurn(() => _update(game));

  Future<void> _update(Game game) async {
    final now = _now();
    final before = await _repo.watch(game.id).first;
    await _repo.save(game.copyWith(updatedAt: now));
    if (before != null && before.status != game.status) {
      await _statusChanged(game.id, game.status, now);
    }
  }

  Future<void> _arrived(Game game) => _repo.addEvent(
    GameEvent(
      gameId: game.id,
      kind: GameEventKind.added,
      status: game.status,
      at: game.addedAt,
    ),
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

  /// Writes a review of [game] as it is now.
  Future<GameEvent> addReview(Game game, {required String text, int? rating}) =>
      _repo.addEvent(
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
  Future<void> reviewNow(String id, {required String text, int? rating}) =>
      _inTurn(() async {
        final current = await _repo.watch(id).first;
        if (current == null) return;
        await addReview(current, text: text, rating: rating);
        if (rating != null && rating != current.rating) {
          await _update(current.copyWith(rating: rating));
        }
      });

  /// Edits a review. If it's the newest one with stars, its stars are
  /// the world's rating again.
  Future<void> editReview(
    GameEvent review, {
    required String text,
    int? rating,
  }) => _inTurn(() async {
    await _repo.updateEvent(
      review.copyWith(
        text: text.trim(),
        rating: rating,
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

  Future<void> deleteReview(GameEvent review) => _repo.deleteEvent(review.id!);

  /// Puts a deleted review back (the "Deshacer").
  Future<GameEvent> restoreReview(GameEvent review) => _repo.addEvent(review);

  Future<void> delete(Game game) => _repo.delete(game.id);

  /// Restores a deleted game exactly as it was (the "Deshacer" after delete).
  Future<void> restore(Game game) => _repo.save(game);

  /// A handful of example worlds, to try the app with an empty library.
  /// TODO(fase-9): remove before launch.
  Future<void> addExamples() async {
    final base = _now();
    const examples = [
      (
        'Hollow Knight',
        GameStatus.jugando,
        ['Metroidvania', 'Indie'],
        'Switch',
        31.0,
        62,
        null,
      ),
      (
        'Elden Ring',
        GameStatus.completo,
        ['Soulslike', 'Mundo abierto', 'RPG'],
        'PC',
        142.0,
        100,
        5,
      ),
      (
        'Celeste',
        GameStatus.terminado,
        ['Plataformas', 'Indie'],
        'PC',
        12.5,
        100,
        5,
      ),
      (
        'Hades',
        GameStatus.terminado,
        ['Roguelike', 'Acción'],
        'Switch',
        48.0,
        80,
        5,
      ),
      (
        'Persona 5 Royal',
        GameStatus.pendiente,
        ['RPG', 'Narrativo'],
        'PlayStation 5',
        0.0,
        0,
        null,
      ),
      (
        'Outer Wilds',
        GameStatus.pendiente,
        ['Aventura', 'Puzzle'],
        'PC',
        0.0,
        0,
        null,
      ),
      (
        'Death Stranding',
        GameStatus.abandonado,
        ['Aventura', 'Mundo abierto'],
        'PlayStation 4',
        9.0,
        15,
        3,
      ),
      (
        'Silksong',
        GameStatus.jugando,
        ['Metroidvania', 'Indie'],
        'Switch 2',
        6.0,
        10,
        null,
      ),
      (
        'Resident Evil 4',
        GameStatus.terminado,
        ['Terror', 'Acción'],
        'PlayStation 5',
        19.0,
        100,
        4,
      ),
    ];
    for (final (i, (title, status, genres, platform, hours, progress, rating))
        in examples.indexed) {
      final at = base.subtract(Duration(days: i * 3, hours: i));
      final game = Game(
        id: newId(at),
        title: title,
        status: status,
        genres: genres,
        platform: platform,
        hours: hours,
        progress: progress,
        rating: rating,
        addedAt: at,
        updatedAt: at,
        finishedAt: status.isStar ? at : null,
      );
      await _repo.save(game);
      await _arrived(game);
    }
  }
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
