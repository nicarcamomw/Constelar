import 'dart:convert';

import '../local/database.dart';

/// Documents by id, as the cloud keeps them.
typedef Docs = Map<String, Map<String, Object?>>;

/// What the cloud had the last time this phone looked, kept on the phone:
/// it lets a sync ask only for what changed since, tell an edit made here
/// from one made elsewhere, and notice what was deleted here while nobody
/// was watching.
///
/// Always written after the library has taken those documents in, never
/// before: what's here has been on this phone.
abstract interface class CloudMirror {
  /// A collection's documents; only [ids], if given.
  Future<Docs> read(String collection, [Iterable<String>? ids]);

  /// Keeps [docs] (collection → documents), all or none. The collections in
  /// [replace] keep nothing else.
  Future<void> write(Map<String, Docs> docs, {Set<String> replace = const {}});

  /// Forgets everything: the next sync reads the whole cloud again.
  Future<void> clear();
}

/// In the phone's database, beside the library: lost or restored with it.
class DriftCloudMirror implements CloudMirror {
  DriftCloudMirror(this._db);

  final AppDatabase _db;

  @override
  Future<Docs> read(String collection, [Iterable<String>? ids]) async {
    final out = <String, Map<String, Object?>>{};
    Future<void> take(List<String>? some) async {
      final query = _db.select(_db.cloudDocs)
        ..where((d) => d.collection.equals(collection));
      if (some != null) query.where((d) => d.id.isIn(some));
      for (final r in await query.get()) {
        out[r.id] = jsonDecode(r.body) as Map<String, Object?>;
      }
    }

    if (ids == null) {
      await take(null);
    } else {
      final list = ids.toList();
      for (var i = 0; i < list.length; i += 500) {
        await take(list.skip(i).take(500).toList());
      }
    }
    return out;
  }

  @override
  Future<void> write(
    Map<String, Docs> docs, {
    Set<String> replace = const {},
  }) => _db.transaction(() async {
    if (replace.isNotEmpty) {
      await (_db.delete(
        _db.cloudDocs,
      )..where((d) => d.collection.isIn(replace))).go();
    }
    await _db.batch((b) {
      for (final MapEntry(key: c, value: of) in docs.entries) {
        b.insertAllOnConflictUpdate(_db.cloudDocs, [
          for (final MapEntry(key: id, value: doc) in of.entries)
            CloudDocsCompanion.insert(
              collection: c,
              id: id,
              body: jsonEncode(doc),
            ),
        ]);
      }
    });
  });

  @override
  Future<void> clear() => _db.delete(_db.cloudDocs).go();
}

/// In memory: tests, and the web preview.
class MemoryCloudMirror implements CloudMirror {
  final data = <String, Map<String, String>>{};

  @override
  Future<Docs> read(String collection, [Iterable<String>? ids]) async {
    final of = data[collection] ?? const <String, String>{};
    return {
      for (final id in ids ?? of.keys)
        if (of[id] case final body?)
          id: jsonDecode(body) as Map<String, Object?>,
    };
  }

  @override
  Future<void> write(
    Map<String, Docs> docs, {
    Set<String> replace = const {},
  }) async {
    replace.forEach(data.remove);
    for (final MapEntry(key: c, value: of) in docs.entries) {
      (data[c] ??= {}).addAll({
        for (final MapEntry(key: id, value: doc) in of.entries)
          id: jsonEncode(doc),
      });
    }
  }

  @override
  Future<void> clear() async => data.clear();
}
