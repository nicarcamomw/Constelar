import '../entities/boveda.dart';

/// Where the Bóvedas are kept: on the phone, and synced like the library.
abstract interface class BovedaRepository {
  /// Every Bóveda, oldest first, re-emitted on each change.
  Stream<List<Boveda>> watchAll();

  Future<void> save(Boveda boveda);

  Future<void> delete(String id);

  /// Empties them all (another account is coming in).
  Future<void> clearAll();
}
