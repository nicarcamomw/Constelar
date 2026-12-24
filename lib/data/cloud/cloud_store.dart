import 'package:cloud_firestore/cloud_firestore.dart';

/// Where a Controller's copy lives: users/{uid}/{collection}/{id}. Values are
/// plain JSON (dates as milliseconds).
///
/// Every write is stamped by the cloud's own clock ([stampField]), so a phone
/// can ask for what changed since it last looked, whatever the clocks of the
/// phones say. The stamp is the store's business: documents come without it.
abstract interface class CloudStore {
  /// A collection's documents, from the cloud itself (never a copy the phone
  /// had: with no connection it fails). With [since], only the ones stamped
  /// after it.
  Future<CloudNews> readNew(String uid, String collection, {int? since});

  /// Changes [ids], looking first at what the cloud has of each: [change]
  /// gets it (null if nothing) and gives what to write (null to leave it).
  /// Nobody else's write lands in between. [change] may be asked more than
  /// once for the same document. With no connection it fails, and nothing is
  /// left on its way.
  Future<void> update(
    String uid,
    String collection,
    Iterable<String> ids,
    Map<String, Object?>? Function(String id, Map<String, Object?>? theirs)
    change,
  );

  /// Writes [docs] over whatever is there.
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
  Future<Map<String, Map<String, Object?>>> readPublic({int limit = 100});

  /// Everything of [uid] in the cloud: each of [collections], their own
  /// document and their public Bóvedas. For deleting the account.
  Future<void> deleteUser(String uid, Iterable<String> collections);

  /// Takes out [ids] of one of [uid]'s collections.
  Future<void> deleteDocs(String uid, String collection, Iterable<String> ids);
}

/// What a collection has new.
class CloudNews {
  const CloudNews(this.docs, {this.newest});

  final Map<String, Map<String, Object?>> docs;

  /// The latest stamp among [docs] (microseconds), or null with none: what
  /// to ask from the next time.
  final int? newest;
}

/// When the cloud took a document in, by its own clock.
const stampField = 'syncedAt';

/// Where public Bóvedas live.
const publicBovedas = 'bovedasPublicas';

class FirestoreCloudStore implements CloudStore {
  FirestoreCloudStore([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid, String c) =>
      _db.collection('users').doc(uid).collection(c);

  /// How long a write may take. With no connection Firestore keeps one
  /// waiting and never answers: that's told as a failure, to try again.
  static const _patience = Duration(seconds: 90);

  static Map<String, Object?> _stamped(Map<String, Object?> doc) => {
    ...doc,
    stampField: FieldValue.serverTimestamp(),
  };

  @override
  Future<CloudNews> readNew(String uid, String collection, {int? since}) async {
    Query<Map<String, dynamic>> query = _col(uid, collection);
    if (since != null) {
      query = query.where(
        stampField,
        isGreaterThan: Timestamp.fromMicrosecondsSinceEpoch(since),
      );
    }
    final snap = await query.get(const GetOptions(source: Source.server));
    int? newest;
    final docs = <String, Map<String, Object?>>{};
    for (final d in snap.docs) {
      final doc = d.data();
      if (doc.remove(stampField) case final Timestamp at) {
        final micros = at.microsecondsSinceEpoch;
        if (newest == null || micros > newest) newest = micros;
      }
      docs[d.id] = doc;
    }
    return CloudNews(docs, newest: newest);
  }

  @override
  Future<void> update(
    String uid,
    String collection,
    Iterable<String> ids,
    Map<String, Object?>? Function(String id, Map<String, Object?>? theirs)
    change,
  ) async {
    final list = ids.toList();
    // A transaction reads its documents one by one: a few in each, and a few
    // of them at once.
    const size = 20, together = 4;
    Future<void> some(List<String> part) => _db.runTransaction((tx) async {
      final writes = <(DocumentReference<Map<String, dynamic>>, Object?)>[];
      for (final id in part) {
        final ref = _col(uid, collection).doc(id);
        final doc = (await tx.get(ref)).data()?..remove(stampField);
        if (change(id, doc) case final next?) writes.add((ref, next));
      }
      for (final (ref, doc) in writes) {
        tx.set(ref, _stamped(doc! as Map<String, Object?>));
      }
    });
    for (var i = 0; i < list.length; i += size * together) {
      await Future.wait([
        for (var j = i; j < i + size * together && j < list.length; j += size)
          some(list.skip(j).take(size).toList()),
      ]);
    }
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
        batch.set(_col(uid, collection).doc(e.key), _stamped(e.value));
      }
      await batch.commit().timeout(_patience);
    }
  }

  @override
  Future<void> writeProfile(String uid, Map<String, Object?> data) => _db
      .collection('users')
      .doc(uid)
      .set(data, SetOptions(merge: true))
      .timeout(_patience);

  @override
  Future<void> writePublic(Map<String, Map<String, Object?>> docs) async {
    final entries = docs.entries.toList();
    for (var i = 0; i < entries.length; i += 400) {
      final batch = _db.batch();
      for (final e in entries.skip(i).take(400)) {
        batch.set(_db.collection(publicBovedas).doc(e.key), e.value);
      }
      await batch.commit().timeout(_patience);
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
      await batch.commit().timeout(_patience);
    }
  }

  @override
  Future<Map<String, Map<String, Object?>>> readPublic({
    int limit = 100,
  }) async {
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
      await batch.commit().timeout(_patience);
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
        await batch.commit().timeout(_patience);
      }
    }

    for (final c in collections) {
      // From the cloud itself: from what the phone had of it, the rest would
      // stay there, with no account left to reach it.
      final snap = await _col(
        uid,
        c,
      ).get(const GetOptions(source: Source.server));
      await deleteAll([for (final d in snap.docs) d.reference]);
    }
    final public = await _db
        .collection(publicBovedas)
        .where('ownerUid', isEqualTo: uid)
        .get(const GetOptions(source: Source.server));
    await deleteAll([for (final d in public.docs) d.reference]);
    await _db.collection('users').doc(uid).delete().timeout(_patience);
  }
}

/// The cloud in memory, for tests.
class MemoryCloudStore implements CloudStore {
  final data = <String, Map<String, Map<String, Object?>>>{};
  final profiles = <String, Map<String, Object?>>{};
  var writes = 0;

  /// How many documents have been read: what Firestore charges for.
  var reads = 0;

  /// The cloud's own clock.
  DateTime Function() clock = DateTime.now;
  final _stamps = <String, Map<String, int>>{};

  Future<Map<String, Map<String, Object?>>> readAll(
    String uid,
    String collection,
  ) async => {
    for (final e in (data['$uid/$collection'] ?? const {}).entries)
      e.key: Map.of(e.value),
  };

  @override
  Future<CloudNews> readNew(String uid, String collection, {int? since}) async {
    final docs = await readAll(uid, collection);
    final stamps = _stamps['$uid/$collection'] ?? const <String, int>{};
    if (since != null) docs.removeWhere((id, _) => (stamps[id] ?? 0) <= since);
    reads += docs.length;
    int? newest;
    for (final id in docs.keys) {
      if (stamps[id] case final at? when newest == null || at > newest) {
        newest = at;
      }
    }
    return CloudNews(docs, newest: newest);
  }

  @override
  Future<void> update(
    String uid,
    String collection,
    Iterable<String> ids,
    Map<String, Object?>? Function(String id, Map<String, Object?>? theirs)
    change,
  ) async {
    final now = data['$uid/$collection'];
    final docs = <String, Map<String, Object?>>{};
    for (final id in ids) {
      reads++;
      final theirs = now?[id];
      final next = change(id, theirs == null ? null : Map.of(theirs));
      if (next != null) docs[id] = next;
    }
    await writeAll(uid, collection, docs);
  }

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
    final at = clock().microsecondsSinceEpoch;
    (_stamps['$uid/$collection'] ??= {}).addAll({
      for (final id in docs.keys) id: at,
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
  Future<Map<String, Map<String, Object?>>> readPublic({
    int limit = 100,
  }) async {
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
