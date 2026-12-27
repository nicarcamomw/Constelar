import 'dart:async';

import 'live_stream.dart';
import '../../domain/repositories/prefs_repository.dart';
import '../local/database.dart';

class DriftPrefsRepository implements PrefsRepository {
  DriftPrefsRepository(this._db);

  final AppDatabase _db;

  /// Only when its own value changes: the table's query runs again on a
  /// write to any key, and each repeat would wake everything that listens
  /// (a setting saved, and every screen built on a setting rebuilt).
  @override
  Stream<String?> watch(String key) =>
      (_db.select(_db.prefs)..where((p) => p.key.equals(key)))
          .watchSingleOrNull()
          .map((r) => r?.value)
          .distinct();

  @override
  Future<void> set(String key, String value) => _db
      .into(_db.prefs)
      .insertOnConflictUpdate(PrefsCompanion.insert(key: key, value: value));

  @override
  Future<void> remove(String key) =>
      (_db.delete(_db.prefs)..where((p) => p.key.equals(key))).go();
}

/// Prefs in memory: for the web preview and tests.
class MemoryPrefsRepository implements PrefsRepository {
  MemoryPrefsRepository([Map<String, String> initial = const {}]) {
    _values.addAll(initial);
  }

  final _values = <String, String>{};
  final _changes = StreamController<void>.broadcast();

  /// Only when its own value changes, as the database's.
  @override
  Stream<String?> watch(String key) =>
      liveValue(_changes.stream, () => _values[key]).distinct();

  @override
  Future<void> set(String key, String value) async {
    _values[key] = value;
    _changes.add(null);
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
