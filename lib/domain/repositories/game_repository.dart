import '../entities/game.dart';

/// The library's storage. Local first: the app works with no account and no
/// network; the cloud (Fase 6) only syncs what's here.
abstract interface class GameRepository {
  /// Every game, re-emitted on each change.
  Stream<List<Game>> watchAll();

  Stream<Game?> watch(String id);

  Future<void> save(Game game);

  Future<void> delete(String id);
}
