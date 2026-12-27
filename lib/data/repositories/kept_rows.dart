import 'dart:async';

import 'package:drift/drift.dart';

import '../local/database.dart';

/// A whole table kept in memory, one copy for everyone who watches it, and
/// brought up to date by reading only what changed: a "+1 h" in a library
/// of a thousand worlds reads one row, not a thousand, and what listens
/// (the screens, the cloud) shares it instead of each making its own.
///
/// What didn't change stays the same object, and with nothing changed the
/// list itself is the same.
abstract class KeptRows<T> {
  KeptRows(this.db, this._table);

  final AppDatabase db;
  final TableInfo<Table, Object?> _table;

  /// The rows as last read; null until then, or when they must be read
  /// whole again.
  List<T>? _now;

  /// Brings [now] up to date, or reads everything when it's null.
  Future<List<T>> read(List<T>? now);

  /// One reading at a time, each after what was written before it was asked.
  Future<void> _turn = Future.value();

  Future<List<T>> _fresh() {
    final next = _turn.then((_) async => _now = await read(_now));
    _turn = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Everything there is, and again after each change to it.
  Stream<List<T>> watch() => Stream.multi((out) {
    List<T>? given;
    var asking = false, again = false;
    Future<void> tell() async {
      // Changes that come while it reads are told together.
      if (asking) {
        again = true;
        return;
      }
      asking = true;
      do {
        again = false;
        try {
          final rows = await _fresh();
          if (out.isClosed) return;
          if (!identical(rows, given)) out.add(given = rows);
        } catch (e, stack) {
          if (out.isClosed) return;
          out.addError(e, stack);
        }
      } while (again);
      asking = false;
    }

    final changes = db
        .tableUpdates(TableUpdateQuery.onTable(_table))
        .listen((_) => tell(), onDone: out.close);
    out.onCancel = changes.cancel;
    tell();
  });
}

/// A table whose rows are told apart by a text id and change in place.
/// Every write goes through [writing], which says what it touches.
class KeptById<T> extends KeptRows<T> {
  KeptById(
    super.db,
    super._table, {
    required this.idOf,
    required this.all,
    required this.some,
  }) {
    // For as long as the database: a write that didn't come through
    // [writing] is seen here, and then everything is read again.
    db.tableUpdates(TableUpdateQuery.onTable(_table)).listen((_) {
      if (!_own && _dirty.isEmpty && _busy.isEmpty) _whole = true;
      _own = false;
    });
  }

  final String Function(T) idOf;
  final Future<List<T>> Function() all;
  final Future<List<T>> Function(List<String> ids) some;

  /// Written since the last reading.
  final _dirty = <String>{};

  /// Being written now, and by how many: read before it's done, one of
  /// them is read again after.
  final _busy = <String, int>{};

  /// Everything may have changed.
  var _whole = false;

  /// A write of ours ended and its change is yet to be heard of.
  var _own = false;

  /// More than these and reading everything is as quick.
  static const _many = 300;

  /// Runs [write], which touches [ids] (null: anything).
  Future<void> writing(
    Iterable<String>? ids,
    Future<void> Function() write,
  ) async {
    final touched = {...?ids};
    for (final id in touched) {
      _busy.update(id, (n) => n + 1, ifAbsent: () => 1);
    }
    try {
      await write();
    } finally {
      _own = true;
      if (ids == null) _whole = true;
      _dirty.addAll(touched);
      for (final id in touched) {
        final n = _busy[id]! - 1;
        n == 0 ? _busy.remove(id) : _busy[id] = n;
      }
    }
  }

  @override
  Future<List<T>> read(List<T>? now) async {
    final ids = {..._dirty, ..._busy.keys};
    final whole = _whole || now == null || ids.length > _many;
    if (!whole && ids.isEmpty) return now;
    _dirty.clear();
    _whole = false;
    try {
      if (whole) return _keeping(now, await all());
      final read = {
        for (final x in await some([...ids])) idOf(x): x,
      };
      var changed = false;
      final out = <T>[];
      for (final had in now) {
        final id = idOf(had);
        if (!ids.contains(id)) {
          out.add(had);
          continue;
        }
        final has = read.remove(id);
        if (has == had) {
          out.add(had);
          continue;
        }
        changed = true;
        if (has != null) out.add(has);
      }
      if (!changed && read.isEmpty) return now;
      // New ones go last, as the table has them.
      return out..addAll(read.values);
    } catch (_) {
      _dirty.addAll(ids);
      _whole |= whole;
      rethrow;
    }
  }

  /// [read], with what's the same as [now] being the same object.
  List<T> _keeping(List<T>? now, List<T> read) {
    if (now == null) return read;
    final had = {for (final x in now) idOf(x): x};
    var same = now.length == read.length;
    for (var i = 0; i < read.length; i++) {
      if (had[idOf(read[i])] case final x? when x == read[i]) read[i] = x;
      same = same && identical(read[i], now[i]);
    }
    return same ? now : read;
  }
}
