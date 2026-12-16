import 'package:drift/drift.dart';

import '../../domain/logic/seron.dart';
import '../../domain/repositories/seron_repository.dart';
import '../local/database.dart';

class DriftSeronRepository implements SeronRepository {
  DriftSeronRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<SeronEntry>> watchEntries() =>
      (_db.select(_db.seronEntries)..orderBy([
            (e) => OrderingTerm.desc(e.at),
            (e) => OrderingTerm.desc(e.id),
          ]))
          .watch()
          .map((rows) => [for (final r in rows) _line(r)]);

  @override
  Future<List<SeronEntry>> credit(List<SeronCredit> credits) {
    if (credits.isEmpty) return Future.value(const []);
    // One transaction: reading what each key holds and topping it up can't interleave.
    return _db.transaction(() async {
      final keys = {for (final c in credits) c.key};
      final sum = _db.seronEntries.amount.sum();
      final rows =
          await (_db.selectOnly(_db.seronEntries)
                ..addColumns([_db.seronEntries.key, sum])
                ..where(_db.seronEntries.key.isIn(keys))
                ..groupBy([_db.seronEntries.key]))
              .get();
      final credited = {
        for (final r in rows) r.read(_db.seronEntries.key)!: r.read(sum) ?? 0,
      };
      final added = SeronRules.topUp(credits, credited);
      await _db.batch(
        (b) =>
            b.insertAll(_db.seronEntries, [for (final e in added) _insert(e)]),
      );
      return added;
    });
  }

  @override
  Future<void> weave(List<SeronEntry> lines) {
    if (lines.isEmpty) return Future.value();
    final theirs = <String, List<SeronEntry>>{};
    for (final e in lines) {
      (theirs[e.key] ??= []).add(e);
    }
    return _db.transaction(() async {
      final mine = <String, List<SeronEntry>>{};
      final rows = await (_db.select(
        _db.seronEntries,
      )..where((e) => e.key.isIn(theirs.keys))).get();
      for (final r in rows) {
        (mine[r.key] ??= []).add(_line(r));
      }
      final changed = {
        for (final MapEntry(:key, :value) in theirs.entries)
          if (SeronRules.weave(mine[key] ?? const [], value) case final joined
              when !SeronRules.sameGrowth(mine[key] ?? const [], joined))
            key: joined,
      };
      await _db.batch((b) {
        b.deleteWhere(_db.seronEntries, (e) => e.key.isIn(changed.keys));
        b.insertAll(_db.seronEntries, [
          for (final lines in changed.values) ...lines.map(_insert),
        ]);
      });
    });
  }

  static SeronEntry _line(SeronRow r) => SeronEntry(
    key: r.key,
    source: r.source,
    amount: r.amount,
    title: r.title,
    at: r.at,
  );

  static SeronEntriesCompanion _insert(SeronEntry e) =>
      SeronEntriesCompanion.insert(
        key: e.key,
        source: e.source,
        amount: e.amount,
        title: e.title,
        at: e.at,
      );

  @override
  Future<void> clearAll() => _db.delete(_db.seronEntries).go();

  @override
  Future<void> forget(Set<String> keys) async {
    if (keys.isEmpty) return;
    await (_db.delete(_db.seronEntries)..where((e) => e.key.isIn(keys))).go();
  }
}

class DriftTrophyRepository implements TrophyRepository {
  DriftTrophyRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<EarnedTrophy>> watchAll() =>
      (_db.select(
        _db.trophies,
      )..orderBy([(t) => OrderingTerm.asc(t.earnedAt)])).watch().map(
        (rows) => [
          for (final r in rows)
            EarnedTrophy(id: r.id, earnedAt: r.earnedAt, seenAt: r.seenAt),
        ],
      );

  @override
  Future<void> earn(String id, DateTime at) => _db
      .into(_db.trophies)
      .insert(
        TrophiesCompanion.insert(id: id, earnedAt: at),
        mode: InsertMode.insertOrIgnore,
      );

  @override
  Future<void> markSeen(String id, DateTime at) =>
      (_db.update(_db.trophies)
            ..where((t) => t.id.equals(id) & t.seenAt.isNull()))
          .write(TrophiesCompanion(seenAt: Value(at)));

  @override
  Future<void> clearAll() => _db.delete(_db.trophies).go();

  @override
  Future<void> forget(Set<String> ids) async {
    if (ids.isEmpty) return;
    await (_db.delete(_db.trophies)..where((t) => t.id.isIn(ids))).go();
  }

  @override
  Future<void> restore(EarnedTrophy trophy) => _db
      .into(_db.trophies)
      .insert(
        TrophiesCompanion.insert(
          id: trophy.id,
          earnedAt: trophy.earnedAt,
          seenAt: Value(trophy.seenAt ?? trophy.earnedAt),
        ),
        mode: InsertMode.insertOrIgnore,
      );
}
