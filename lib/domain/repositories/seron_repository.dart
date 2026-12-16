import '../logic/seron.dart';

/// The Seron ledger: what it holds never goes down.
abstract interface class SeronRepository {
  /// Every line, newest first, re-emitted on each change.
  Stream<List<SeronEntry>> watchEntries();

  /// Tops each credit's key up to its amount, in one step, and returns the
  /// lines it added (none if the ledger already held that much).
  Future<List<SeronEntry>> credit(List<SeronCredit> credits);

  /// Joins another phone's [lines] into these ([SeronRules.weave]), in one
  /// step: each key keeps the days of both and the higher total.
  Future<void> weave(List<SeronEntry> lines);

  /// Empties the ledger (another account is coming in).
  Future<void> clearAll();

  /// Takes out every line of [keys]. Never for what was earned: only for
  /// what a measuring build filled in by mistake (see PerfSeed).
  Future<void> forget(Set<String> keys);
}

/// A Usurpador the Controller has earned. Once earned it stays.
class EarnedTrophy {
  const EarnedTrophy({required this.id, required this.earnedAt, this.seenAt});

  final String id;
  final DateTime earnedAt;

  /// When the "trofeo ganado" reveal was shown; null until then.
  final DateTime? seenAt;

  @override
  bool operator ==(Object other) =>
      other is EarnedTrophy &&
      other.id == id &&
      other.earnedAt == earnedAt &&
      other.seenAt == seenAt;

  @override
  int get hashCode => Object.hash(id, earnedAt, seenAt);
}

/// The trophy case.
abstract interface class TrophyRepository {
  /// Every earned trophy, oldest first.
  Stream<List<EarnedTrophy>> watchAll();

  /// Records the trophy; earning it again changes nothing.
  Future<void> earn(String id, DateTime at);

  Future<void> markSeen(String id, DateTime at);

  /// Puts back a trophy as it was (from the cloud): its own dates, no reveal.
  /// Nothing happens if it's already earned here.
  Future<void> restore(EarnedTrophy trophy);

  /// Empties the trophy case (another account is coming in).
  Future<void> clearAll();

  /// Takes back the trophies of [ids]. Never for one really won: only for
  /// those a measuring build's made-up library won (see PerfSeed).
  Future<void> forget(Set<String> ids);
}
