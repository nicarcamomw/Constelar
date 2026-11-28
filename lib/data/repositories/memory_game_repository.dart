import 'dart:async';

import '../../domain/entities/game.dart';
import '../../domain/repositories/game_repository.dart';

/// A library that lives only in memory: for the web preview and tests.
class MemoryGameRepository implements GameRepository {
  MemoryGameRepository([Iterable<Game> initial = const []]) {
    for (final g in initial) {
      _games[g.id] = g;
    }
  }

  final _games = <String, Game>{};
  final _changes = StreamController<void>.broadcast();

  List<Game> get _snapshot => List.unmodifiable(_games.values);

  @override
  Stream<List<Game>> watchAll() async* {
    yield _snapshot;
    yield* _changes.stream.map((_) => _snapshot);
  }

  @override
  Stream<Game?> watch(String id) async* {
    yield _games[id];
    yield* _changes.stream.map((_) => _games[id]);
  }

  @override
  Future<void> save(Game game) async {
    _games[game.id] = game;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _games.remove(id);
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
