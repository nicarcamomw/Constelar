import 'package:drift/drift.dart';

import '../../domain/entities/game.dart';
import '../../domain/entities/game_event.dart';
import '../../domain/repositories/game_repository.dart';
import '../local/database.dart';
import 'kept_rows.dart';

class DriftGameRepository implements GameRepository {
  DriftGameRepository(this._db);

  final AppDatabase _db;

  late final _kept = KeptById<Game>(
    _db,
    _db.games,
    idOf: (x) => x.id,
    all: () => _db.select(_db.games).map(_toGame).get(),
    // The new ones in the order the table has them.
    some: (ids) =>
        (_db.select(_db.games)
              ..where((x) => x.id.isIn(ids))
              ..orderBy([(x) => OrderingTerm.asc(x.rowId)]))
            .map(_toGame)
            .get(),
  );

  /// The journal of every world, kept too. A new line has no id until it's
  /// written: it's touched as [_newLine], and is one past the last read.
  late final _keptEvents = KeptById<GameEvent>(
    _db,
    _db.gameEvents,
    idOf: (e) => '${e.id}',
    all: () {
      _lastLine = 0;
      return _lines((e) => const Constant(true));
    },
    some: (ids) => _lines(
      (e) =>
          e.id.isBiggerThanValue(_lastLine) |
          e.id.isIn([for (final id in ids) ?int.tryParse(id)]),
    ),
  );
  static const _newLine = 'new';
  var _lastLine = 0;

  Future<List<GameEvent>> _lines(
    Expression<bool> Function($GameEventsTable) which,
  ) async {
    final lines =
        await (_db.select(_db.gameEvents)
              ..where(which)
              ..orderBy([(e) => OrderingTerm.asc(e.id)]))
            .map(_toEvent)
            .get();
    if (lines.lastOrNull?.id case final id? when id > _lastLine) _lastLine = id;
    return lines;
  }

  @override
  Stream<List<Game>> watchAll() => _kept.watch();

  @override
  Stream<Game?> watch(String id) =>
      (_db.select(_db.games)..where((g) => g.id.equals(id)))
          .watchSingleOrNull()
          .map((r) => r == null ? null : _toGame(r));

  @override
  Future<void> save(Game game) => _kept.writing([
    game.id,
  ], () => _db.into(_db.games).insertOnConflictUpdate(_toRow(game)));

  @override
  Future<void> saveAll(Iterable<Game> games) {
    final all = [...games];
    return _kept.writing(
      [for (final g in all) g.id],
      () => _db.batch(
        (b) => b.insertAllOnConflictUpdate(_db.games, [...all.map(_toRow)]),
      ),
    );
  }

  @override
  Future<void> delete(String id) => _kept.writing([
    id,
  ], () => (_db.delete(_db.games)..where((g) => g.id.equals(id))).go());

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
  Stream<List<GameEvent>> watchAllEvents() => _keptEvents.watch();

  @override
  Future<GameEvent> addEvent(GameEvent event) async {
    var id = 0;
    await _keptEvents.writing([_newLine], () async {
      id = await _db.into(_db.gameEvents).insert(_toEventRow(event));
    });
    return event.copyWith(id: id);
  }

  @override
  Future<void> addEvents(Iterable<GameEvent> events) {
    final rows = [...events.map(_toEventRow)];
    return _keptEvents.writing([
      _newLine,
    ], () => _db.batch((b) => b.insertAll(_db.gameEvents, rows)));
  }

  @override
  Future<void> updateEvent(GameEvent event) => _keptEvents.writing(
    ['${event.id}'],
    () => (_db.update(_db.gameEvents)..where((e) => e.id.equals(event.id!)))
        .write(
          GameEventsCompanion(
            rating: Value(event.rating),
            body: Value(event.text),
            editedAt: Value(event.editedAt),
          ),
        ),
  );

  @override
  Future<void> clearAll() => _kept.writing(
    null,
    () => _keptEvents.writing(
      null,
      () => _db.transaction(() async {
        await _db.delete(_db.gameEvents).go();
        await _db.delete(_db.games).go();
      }),
    ),
  );

  @override
  Future<void> deleteEvent(int id) => _keptEvents.writing([
    '$id',
  ], () => (_db.delete(_db.gameEvents)..where((e) => e.id.equals(id))).go());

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
    camino: r.camino,
    rango: r.rango,
    logros: r.logros ?? const {},
    hallados: r.hallados ?? const {},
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
    camino: Value(g.camino),
    rango: Value(g.rango),
    logros: Value(g.logros.isEmpty ? null : g.logros),
    hallados: Value(g.hallados.isEmpty ? null : g.hallados),
  );
}
