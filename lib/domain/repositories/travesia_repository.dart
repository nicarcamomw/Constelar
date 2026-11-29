import '../travesias/travesia.dart';

/// Travesías, once planned, stay as they were made.
abstract interface class TravesiaRepository {
  /// Every Travesía, newest period first.
  Stream<List<Travesia>> watchAll();

  /// Stores [plan]; ones already stored (same id) are left as they are.
  Future<void> addAll(List<Travesia> plan);

  /// Marks it done, once.
  Future<void> complete(String id, DateTime at);

  /// Marks its "cumplida" notice as shown, once.
  Future<void> markSeen(String id, DateTime at);
}
