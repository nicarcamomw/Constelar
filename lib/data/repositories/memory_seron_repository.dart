import 'dart:async';

import 'live_stream.dart';
import '../../domain/logic/seron.dart';
import '../../domain/repositories/seron_repository.dart';

/// A ledger in memory: for the web preview and tests.
class MemorySeronRepository implements SeronRepository {
  MemorySeronRepository([Iterable<SeronEntry> initial = const []]) {
    _entries.addAll(initial);
  }

  final _entries = <SeronEntry>[];
  final _changes = StreamController<void>.broadcast();

  List<SeronEntry> get _snapshot {
    final out = [..._entries.reversed]..sort((a, b) => b.at.compareTo(a.at));
    return List.unmodifiable(out);
  }

  @override
  Stream<List<SeronEntry>> watchEntries() =>
      liveValue(_changes.stream, () => _snapshot);

  @override
  Future<List<SeronEntry>> credit(List<SeronCredit> credits) async {
    final credited = <String, int>{};
    for (final e in _entries) {
      credited[e.key] = (credited[e.key] ?? 0) + e.amount;
    }
    final added = SeronRules.topUp(credits, credited);
    if (added.isNotEmpty) {
      _entries.addAll(added);
      _changes.add(null);
    }
    return added;
  }

  @override
  Future<void> weave(List<SeronEntry> lines) async {
    final theirs = <String, List<SeronEntry>>{};
    for (final e in lines) {
      (theirs[e.key] ??= []).add(e);
    }
    for (final MapEntry(:key, :value) in theirs.entries) {
      final mine = [
        for (final e in _entries)
          if (e.key == key) e,
      ];
      final joined = SeronRules.weave(mine, value);
      if (SeronRules.sameGrowth(mine, joined)) continue;
      _entries
        ..removeWhere((e) => e.key == key)
        ..addAll(joined);
    }
    _changes.add(null);
  }

  @override
  Future<void> clearAll() async {
    _entries.clear();
    _changes.add(null);
  }

  @override
  Future<void> forget(Set<String> keys) async {
    if (keys.isEmpty) return;
    _entries.removeWhere((e) => keys.contains(e.key));
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}

class MemoryTrophyRepository implements TrophyRepository {
  MemoryTrophyRepository([Iterable<EarnedTrophy> initial = const []]) {
    for (final t in initial) {
      _trophies[t.id] = t;
    }
  }

  final _trophies = <String, EarnedTrophy>{};
  final _changes = StreamController<void>.broadcast();

  List<EarnedTrophy> get _snapshot => List.unmodifiable(
    _trophies.values.toList()..sort((a, b) => a.earnedAt.compareTo(b.earnedAt)),
  );

  @override
  Stream<List<EarnedTrophy>> watchAll() =>
      liveValue(_changes.stream, () => _snapshot);

  @override
  Future<void> earn(String id, DateTime at) async {
    if (_trophies.containsKey(id)) return;
    _trophies[id] = EarnedTrophy(id: id, earnedAt: at);
    _changes.add(null);
  }

  @override
  Future<void> markSeen(String id, DateTime at) async {
    final t = _trophies[id];
    if (t == null || t.seenAt != null) return;
    _trophies[id] = EarnedTrophy(id: id, earnedAt: t.earnedAt, seenAt: at);
    _changes.add(null);
  }

  @override
  Future<void> clearAll() async {
    _trophies.clear();
    _changes.add(null);
  }

  @override
  Future<void> forget(Set<String> ids) async {
    if (ids.isEmpty) return;
    _trophies.removeWhere((id, _) => ids.contains(id));
    _changes.add(null);
  }

  @override
  Future<void> restore(EarnedTrophy trophy) async {
    if (_trophies.containsKey(trophy.id)) return;
    _trophies[trophy.id] = EarnedTrophy(
      id: trophy.id,
      earnedAt: trophy.earnedAt,
      seenAt: trophy.seenAt ?? trophy.earnedAt,
    );
    _changes.add(null);
  }

  Future<void> dispose() => _changes.close();
}
