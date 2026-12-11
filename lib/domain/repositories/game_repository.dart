import '../entities/game.dart';
import '../entities/game_event.dart';

/// The library's storage. Local first: the app works with no account and no
/// network; the cloud (Fase 6) only syncs what's here.
abstract interface class GameRepository {
  /// Every game, re-emitted on each change.
  Stream<List<Game>> watchAll();

  Stream<Game?> watch(String id);

  Future<void> save(Game game);

  /// Saves many at once, told as a single change (a library coming in from
  /// the cloud).
  Future<void> saveAll(Iterable<Game> games);

  /// Removes the game. Its journal stays, so an undo brings it all back.
  Future<void> delete(String id);

  /// A world's journal (history and reviews), oldest first.
  Stream<List<GameEvent>> watchEvents(String gameId);

  /// Every world's journal at once (for the cloud).
  Stream<List<GameEvent>> watchAllEvents();

  /// Saves a journal line and returns it with its id.
  Future<GameEvent> addEvent(GameEvent event);

  /// Saves many journal lines at once, told as a single change.
  Future<void> addEvents(Iterable<GameEvent> events);

  /// Rewrites a saved line (a review being edited).
  Future<void> updateEvent(GameEvent event);

  Future<void> deleteEvent(int id);

  /// Empties the library and its journal (another account is coming in).
  Future<void> clearAll();
}
