/// Skies a Controller can wear, earned with Seron. Stored by [name]: never
/// rename one.
enum SkyTheme {
  vacio('Vacío', 0, 'El cielo de siempre: azul hondo y nebulosas tranquilas.'),
  nebulosa('Nebulosa violeta', 5000, 'Una nube violeta se abre detrás de Tsuki.'),
  aurora('Aurora', 15000, 'Cortinas verdes y azules ondean sobre Asobi.'),
  eclipse('Eclipse', 30000, 'La luz se apaga y solo arde el borde de las cosas.');

  const SkyTheme(this.label, this.seron, this.description);
  final String label;

  /// Seron needed to wear it.
  final int seron;
  final String description;

  bool unlockedAt(int seronTotal) => seronTotal >= seron;

  static SkyTheme byName(String? name) => values.firstWhere((t) => t.name == name, orElse: () => vacio);
}
