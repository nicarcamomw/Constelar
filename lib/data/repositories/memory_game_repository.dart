import 'dart:async';

import 'live_stream.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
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
  Stream<List<Game>> watchAll() => liveValue(_changes.stream, () => _snapshot);

  @override
  Stream<Game?> watch(String id) =>
      liveValue(_changes.stream, () => _games[id]);

  @override
  Future<void> save(Game game) async {
    _games[game.id] = game;
    _changes.add(null);
  }

  @override
  Future<void> saveAll(Iterable<Game> games) async {
    for (final g in games) {
      _games[g.id] = g;
    }
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _games.remove(id);
    _changes.add(null);
  }

  final _events = <GameEvent>[];
  var _nextEventId = 1;

  List<GameEvent> _eventsOf(String gameId) {
    final list = _events.where((e) => e.gameId == gameId).toList()
      ..sort((a, b) {
        final c = a.at.compareTo(b.at);
        return c != 0 ? c : a.id!.compareTo(b.id!);
      });
    return List.unmodifiable(list);
  }

  @override
  Stream<List<GameEvent>> watchEvents(String gameId) =>
      liveValue(_changes.stream, () => _eventsOf(gameId));

  @override
  Stream<List<GameEvent>> watchAllEvents() =>
      liveValue(_changes.stream, () => List<GameEvent>.unmodifiable(_events));

  @override
  Future<GameEvent> addEvent(GameEvent event) async {
    final saved = event.copyWith(id: _nextEventId++);
    _events.add(saved);
    _changes.add(null);
    return saved;
  }

  @override
  Future<void> addEvents(Iterable<GameEvent> events) async {
    for (final e in events) {
      _events.add(e.copyWith(id: _nextEventId++));
    }
    _changes.add(null);
  }

  @override
  Future<void> updateEvent(GameEvent event) async {
    final i = _events.indexWhere((e) => e.id == event.id);
    if (i < 0) return;
    _events[i] = event;
    _changes.add(null);
  }

  @override
  Future<void> clearAll() async {
    _games.clear();
    _events.clear();
    _changes.add(null);
  }

  @override
  Future<void> deleteEvent(int id) async {
    _events.removeWhere((e) => e.id == id);
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
