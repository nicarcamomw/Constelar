/// Skies a Controller can wear, earned with Seron. Stored by [name]: never
/// rename one.
enum SkyTheme {
  vacio(0),
  nebulosa(5000),
  aurora(15000),
  eclipse(30000);

  const SkyTheme(this.seron);

  /// Seron needed to wear it.
  final int seron;

  bool unlockedAt(int seronTotal) => seronTotal >= seron;

  static SkyTheme byName(String? name) =>
      values.firstWhere((t) => t.name == name, orElse: () => vacio);
}
