import 'dart:async';

import 'package:drift/drift.dart';

import 'live_stream.dart';
import '../../domain/entities/boveda.dart';
import '../../domain/repositories/boveda_repository.dart';
import '../local/database.dart';

class DriftBovedaRepository implements BovedaRepository {
  DriftBovedaRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Boveda>> watchAll() =>
      (_db.select(_db.bovedas)..orderBy([
            (b) => OrderingTerm.asc(b.createdAt),
            (b) => OrderingTerm.asc(b.id),
          ]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                Boveda(
                  id: r.id,
                  name: r.name,
                  gameIds: r.gameIds,
                  isPublic: r.isPublic,
                  note: r.note,
                  coverId: r.coverId,
                  createdAt: r.createdAt,
                  updatedAt: r.updatedAt,
                ),
            ],
          );

  @override
  Future<void> save(Boveda b) => _db
      .into(_db.bovedas)
      .insertOnConflictUpdate(
        BovedasCompanion.insert(
          id: b.id,
          name: b.name,
          gameIds: Value(b.gameIds),
          isPublic: Value(b.isPublic),
          note: Value(b.note),
          coverId: Value(b.coverId),
          createdAt: b.createdAt,
          updatedAt: b.updatedAt,
        ),
      );

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.bovedas)..where((b) => b.id.equals(id))).go();

  @override
  Future<void> clearAll() => _db.delete(_db.bovedas).go();
}

/// For tests and the web preview.
class MemoryBovedaRepository implements BovedaRepository {
  final _items = <String, Boveda>{};
  final _changes = StreamController<void>.broadcast();

  List<Boveda> get _sorted => _items.values.toList()
    ..sort((a, b) {
      final c = a.createdAt.compareTo(b.createdAt);
      return c != 0 ? c : a.id.compareTo(b.id);
    });

  @override
  Stream<List<Boveda>> watchAll() => liveValue(_changes.stream, () => _sorted);

  @override
  Future<void> save(Boveda boveda) async {
    _items[boveda.id] = boveda;
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
    _changes.add(null);
  }

  @override
  Future<void> clearAll() async {
    _items.clear();
    _changes.add(null);
  }

  void dispose() => _changes.close();
}
