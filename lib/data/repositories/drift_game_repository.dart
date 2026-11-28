import 'package:drift/drift.dart';

import '../../domain/entities/game.dart';
import '../../domain/repositories/game_repository.dart';
import '../local/database.dart';

class DriftGameRepository implements GameRepository {
  DriftGameRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Game>> watchAll() => _db.select(_db.games).watch().map((rows) => rows.map(_toGame).toList());

  @override
  Stream<Game?> watch(String id) =>
      (_db.select(_db.games)..where((g) => g.id.equals(id))).watchSingleOrNull().map((r) => r == null ? null : _toGame(r));

  @override
  Future<void> save(Game game) => _db.into(_db.games).insertOnConflictUpdate(_toRow(game));

  @override
  Future<void> delete(String id) => (_db.delete(_db.games)..where((g) => g.id.equals(id))).go();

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
      );
}
