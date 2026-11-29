import 'dart:async';

import 'package:drift/drift.dart';

import '../../domain/repositories/travesia_repository.dart';
import '../../domain/travesias/travesia.dart';
import '../local/database.dart';

class DriftTravesiaRepository implements TravesiaRepository {
  DriftTravesiaRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Travesia>> watchAll() =>
      (_db.select(_db.travesias)..orderBy([
            (t) => OrderingTerm.desc(t.startsAt),
            (t) => OrderingTerm.asc(t.span),
            (t) => OrderingTerm.asc(t.id),
          ]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                Travesia(
                  id: r.id,
                  span: r.span,
                  kind: r.kind,
                  target: r.target,
                  reward: r.reward,
                  genre: r.genre,
                  start: r.startsAt,
                  end: r.endsAt,
                  completedAt: r.completedAt,
                  seenAt: r.seenAt,
                ),
            ],
          );

  @override
  Future<void> addAll(List<Travesia> plan) => _db.batch(
    (b) => b.insertAll(_db.travesias, [
      for (final t in plan)
        TravesiasCompanion.insert(
          id: t.id,
          span: t.span,
          kind: t.kind,
          target: t.target,
          reward: t.reward,
          genre: Value(t.genre),
          startsAt: t.start,
          endsAt: t.end,
        ),
    ], mode: InsertMode.insertOrIgnore),
  );

  @override
  Future<void> complete(String id, DateTime at) =>
      (_db.update(_db.travesias)
            ..where((t) => t.id.equals(id) & t.completedAt.isNull()))
          .write(TravesiasCompanion(completedAt: Value(at)));

  @override
  Future<void> markSeen(String id, DateTime at) =>
      (_db.update(_db.travesias)
            ..where((t) => t.id.equals(id) & t.seenAt.isNull()))
          .write(TravesiasCompanion(seenAt: Value(at)));
}

/// Travesías in memory: for the web preview and tests.
class MemoryTravesiaRepository implements TravesiaRepository {
  MemoryTravesiaRepository([Iterable<Travesia> initial = const []]) {
    for (final t in initial) {
      _all[t.id] = t;
    }
  }

  final _all = <String, Travesia>{};
  final _changes = StreamController<void>.broadcast();

  List<Travesia> get _snapshot => List.unmodifiable(
    _all.values.toList()..sort((a, b) {
      final c = b.start.compareTo(a.start);
      if (c != 0) return c;
      final s = a.span.index.compareTo(b.span.index);
      return s != 0 ? s : a.id.compareTo(b.id);
    }),
  );

  @override
  Stream<List<Travesia>> watchAll() async* {
    yield _snapshot;
    yield* _changes.stream.map((_) => _snapshot);
  }

  @override
  Future<void> addAll(List<Travesia> plan) async {
    var changed = false;
    for (final t in plan) {
      if (_all.containsKey(t.id)) continue;
      _all[t.id] = t;
      changed = true;
    }
    if (changed) _changes.add(null);
  }

  @override
  Future<void> complete(String id, DateTime at) async {
    final t = _all[id];
    if (t == null || t.isDone) return;
    _all[id] = t.completed(at);
    _changes.add(null);
  }

  @override
  Future<void> markSeen(String id, DateTime at) async {
    final t = _all[id];
    if (t == null || t.seenAt != null) return;
    _all[id] = Travesia(
      id: t.id,
      span: t.span,
      kind: t.kind,
      target: t.target,
      reward: t.reward,
      start: t.start,
      end: t.end,
      genre: t.genre,
      completedAt: t.completedAt,
      seenAt: at,
    );
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
