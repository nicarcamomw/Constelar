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
}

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
}
