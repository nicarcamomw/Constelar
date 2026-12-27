/// Small choices kept on the device, by key.
abstract interface class PrefsRepository {
  /// The value, re-emitted on each change; null if never set.
  Stream<String?> watch(String key);

  Future<void> set(String key, String value);

  /// As if [key] had never been set.
  Future<void> remove(String key);
}
