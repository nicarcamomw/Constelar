import 'package:cloud_firestore/cloud_firestore.dart';

/// Where a Controller's copy lives: users/{uid}/{collection}/{id}. Values are
/// plain JSON (dates as milliseconds).
abstract interface class CloudStore {
  Future<Map<String, Map<String, Object?>>> readAll(
    String uid,
    String collection,
  );

  Future<void> writeAll(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> docs,
  );

  /// The user's own document (a summary: name, level, Seron).
  Future<void> writeProfile(String uid, Map<String, Object?> data);

  /// Public Bóvedas, readable by anyone: bovedasPublicas/{uid}_{id}.
  Future<void> writePublic(Map<String, Map<String, Object?>> docs);

  Future<void> deletePublic(Iterable<String> ids);

  /// The most recently updated public Bóvedas, newest first.
  Future<Map<String, Map<String, Object?>>> readPublic({int limit = 50});

  /// Everything of [uid] in the cloud: each of [collections], their own
  /// document and their public Bóvedas. For deleting the account.
  Future<void> deleteUser(String uid, Iterable<String> collections);

  /// Takes out [ids] of one of [uid]'s collections.
  Future<void> deleteDocs(String uid, String collection, Iterable<String> ids);
}

/// Where public Bóvedas live.
const publicBovedas = 'bovedasPublicas';

class FirestoreCloudStore implements CloudStore {
  FirestoreCloudStore([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid, String c) =>
      _db.collection('users').doc(uid).collection(c);

  @override
  Future<Map<String, Map<String, Object?>>> readAll(
    String uid,
    String collection,
  ) async {
    final snap = await _col(uid, collection).get();
    return {for (final d in snap.docs) d.id: d.data()};
  }

  @override
  Future<void> writeAll(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> docs,
  ) async {
    final entries = docs.entries.toList();
    // Firestore batches hold up to 500 writes.
    for (var i = 0; i < entries.length; i += 400) {
      final batch = _db.batch();
      for (final e in entries.skip(i).take(400)) {
        batch.set(_col(uid, collection).doc(e.key), e.value);
      }
      await batch.commit();
    }
  }

  @override
  Future<void> writeProfile(String uid, Map<String, Object?> data) =>
      _db.collection('users').doc(uid).set(data, SetOptions(merge: true));

  @override
  Future<void> writePublic(Map<String, Map<String, Object?>> docs) async {
    final entries = docs.entries.toList();
    for (var i = 0; i < entries.length; i += 400) {
      final batch = _db.batch();
      for (final e in entries.skip(i).take(400)) {
        batch.set(_db.collection(publicBovedas).doc(e.key), e.value);
      }
      await batch.commit();
    }
  }

  @override
  Future<void> deletePublic(Iterable<String> ids) async {
    final list = ids.toList();
    for (var i = 0; i < list.length; i += 400) {
      final batch = _db.batch();
      for (final id in list.skip(i).take(400)) {
        batch.delete(_db.collection(publicBovedas).doc(id));
      }
      await batch.commit();
    }
  }

  @override
  Future<Map<String, Map<String, Object?>>> readPublic({int limit = 50}) async {
    final snap = await _db
        .collection(publicBovedas)
        .orderBy('updatedAt', descending: true)
        .limit(limit)
        .get();
    return {for (final d in snap.docs) d.id: d.data()};
  }

  @override
  Future<void> deleteDocs(
    String uid,
    String collection,
    Iterable<String> ids,
  ) async {
    final refs = [for (final id in ids) _col(uid, collection).doc(id)];
    for (var i = 0; i < refs.length; i += 400) {
      final batch = _db.batch();
      for (final r in refs.skip(i).take(400)) {
        batch.delete(r);
      }
      await batch.commit();
    }
  }

  @override
  Future<void> deleteUser(String uid, Iterable<String> collections) async {
    Future<void> deleteAll(List<DocumentReference> refs) async {
      for (var i = 0; i < refs.length; i += 400) {
        final batch = _db.batch();
        for (final r in refs.skip(i).take(400)) {
          batch.delete(r);
        }
        await batch.commit();
      }
    }

    for (final c in collections) {
      final snap = await _col(uid, c).get();
      await deleteAll([for (final d in snap.docs) d.reference]);
    }
    final public = await _db
        .collection(publicBovedas)
        .where('ownerUid', isEqualTo: uid)
        .get();
    await deleteAll([for (final d in public.docs) d.reference]);
    await _db.collection('users').doc(uid).delete();
  }
}

/// The cloud in memory, for tests.
class MemoryCloudStore implements CloudStore {
  final data = <String, Map<String, Map<String, Object?>>>{};
  final profiles = <String, Map<String, Object?>>{};
  var writes = 0;

  @override
  Future<Map<String, Map<String, Object?>>> readAll(
    String uid,
    String collection,
  ) async => {
    for (final e in (data['$uid/$collection'] ?? const {}).entries)
      e.key: Map.of(e.value),
  };

  @override
  Future<void> writeAll(
    String uid,
    String collection,
    Map<String, Map<String, Object?>> docs,
  ) async {
    if (docs.isEmpty) return;
    writes++;
    (data['$uid/$collection'] ??= {}).addAll({
      for (final e in docs.entries) e.key: Map.of(e.value),
    });
  }

  @override
  Future<void> writeProfile(String uid, Map<String, Object?> data) async {
    (profiles[uid] ??= {}).addAll(data);
  }

  final public = <String, Map<String, Object?>>{};

  @override
  Future<void> writePublic(Map<String, Map<String, Object?>> docs) async {
    if (docs.isEmpty) return;
    writes++;
    public.addAll({for (final e in docs.entries) e.key: Map.of(e.value)});
  }

  @override
  Future<void> deletePublic(Iterable<String> ids) async {
    for (final id in ids) {
      public.remove(id);
    }
  }

  @override
  Future<Map<String, Map<String, Object?>>> readPublic({int limit = 50}) async {
    final sorted = public.entries.toList()
      ..sort(
        (a, b) => ((b.value['updatedAt'] as num?) ?? 0).compareTo(
          (a.value['updatedAt'] as num?) ?? 0,
        ),
      );
    return {for (final e in sorted.take(limit)) e.key: Map.of(e.value)};
  }

  @override
  Future<void> deleteDocs(
    String uid,
    String collection,
    Iterable<String> ids,
  ) async {
    data['$uid/$collection']?.removeWhere((id, _) => ids.contains(id));
  }

  @override
  Future<void> deleteUser(String uid, Iterable<String> collections) async {
    for (final c in collections) {
      data.remove('$uid/$c');
    }
    profiles.remove(uid);
    public.removeWhere((_, v) => v['ownerUid'] == uid);
  }
}
