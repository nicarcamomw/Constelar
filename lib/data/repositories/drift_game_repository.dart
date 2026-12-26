import 'package:drift/drift.dart';

import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
import '../../domain/repositories/game_repository.dart';
import '../local/database.dart';

class DriftGameRepository implements GameRepository {
  DriftGameRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Game>> watchAll() =>
      _db.select(_db.games).watch().map((rows) => rows.map(_toGame).toList());

  @override
  Stream<Game?> watch(String id) =>
      (_db.select(_db.games)..where((g) => g.id.equals(id)))
          .watchSingleOrNull()
          .map((r) => r == null ? null : _toGame(r));

  @override
  Future<void> save(Game game) =>
      _db.into(_db.games).insertOnConflictUpdate(_toRow(game));

  @override
  Future<void> saveAll(Iterable<Game> games) => _db.batch(
    (b) => b.insertAllOnConflictUpdate(_db.games, games.map(_toRow).toList()),
  );

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.games)..where((g) => g.id.equals(id))).go();

  @override
  Stream<List<GameEvent>> watchEvents(String gameId) =>
      (_db.select(_db.gameEvents)
            ..where((e) => e.gameId.equals(gameId))
            ..orderBy([
              (e) => OrderingTerm.asc(e.at),
              (e) => OrderingTerm.asc(e.id),
            ]))
          .watch()
          .map((rows) => rows.map(_toEvent).toList());

  @override
  Stream<List<GameEvent>> watchAllEvents() =>
      (_db.select(_db.gameEvents)..orderBy([(e) => OrderingTerm.asc(e.id)]))
          .watch()
          .map((rows) => rows.map(_toEvent).toList());

  @override
  Future<GameEvent> addEvent(GameEvent event) async {
    final id = await _db.into(_db.gameEvents).insert(_toEventRow(event));
    return event.copyWith(id: id);
  }

  @override
  Future<void> addEvents(Iterable<GameEvent> events) => _db.batch(
    (b) => b.insertAll(_db.gameEvents, events.map(_toEventRow).toList()),
  );

  @override
  Future<void> updateEvent(GameEvent event) =>
      (_db.update(_db.gameEvents)..where((e) => e.id.equals(event.id!))).write(
        GameEventsCompanion(
          rating: Value(event.rating),
          body: Value(event.text),
          editedAt: Value(event.editedAt),
        ),
      );

  @override
  Future<void> clearAll() => _db.transaction(() async {
    await _db.delete(_db.gameEvents).go();
    await _db.delete(_db.games).go();
  });

  @override
  Future<void> deleteEvent(int id) =>
      (_db.delete(_db.gameEvents)..where((e) => e.id.equals(id))).go();

  static GameEventsCompanion _toEventRow(GameEvent e) =>
      GameEventsCompanion.insert(
        gameId: e.gameId,
        kind: e.kind,
        status: Value(e.status),
        rating: Value(e.rating),
        body: Value(e.text),
        editedAt: Value(e.editedAt),
        at: e.at,
      );

  static GameEvent _toEvent(GameEventRow r) => GameEvent(
    id: r.id,
    gameId: r.gameId,
    kind: r.kind,
    status: r.status,
    rating: r.rating,
    text: r.body,
    editedAt: r.editedAt,
    at: r.at,
  );

  static Game _toGame(GameRow r) => Game(
    id: r.id,
    title: r.title,
    status: r.status,
    genres: r.genres,
    platform: r.platform,
    hours: r.hours,
    progress: r.progress,
    rating: r.rating,
    notes: r.notes,
    coverUrl: r.coverUrl,
    igdbId: r.igdbId,
    addedAt: r.addedAt,
    updatedAt: r.updatedAt,
    finishedAt: r.finishedAt,
    owned: r.owned,
    capsule: r.capsule,
  );

  static GamesCompanion _toRow(Game g) => GamesCompanion.insert(
    id: g.id,
    title: g.title,
    status: g.status,
    genres: Value(g.genres),
    platform: Value(g.platform),
    hours: Value(g.hours),
    progress: Value(g.progress),
    rating: Value(g.rating),
    notes: Value(g.notes),
    coverUrl: Value(g.coverUrl),
    igdbId: Value(g.igdbId),
    addedAt: g.addedAt,
    updatedAt: g.updatedAt,
    finishedAt: Value(g.finishedAt),
    owned: Value(g.owned),
    capsule: Value(g.capsule),
  );
}
