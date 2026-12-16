/// Sunny's Ciclos: the stages of its collection. As the Moon has her phases,
/// the Sun has its cycles, and each one shows a deeper layer of its fire,
/// from the inside out: what you see with your eyes, then the chromosphere,
/// then the corona.
///
/// Each opens at a level of the Controller (one level for both ambientes:
/// when Sunny has its own energy, it adds to the same level). Once open, a
/// Ciclo stays open, and any open one can be shown.
enum CicloSolar {
  /// Ciclo I: the photosphere, the Sun in visible light, where La Mancha
  /// shows best.
  fotosfera(1, 'I', 1),

  /// Ciclo II: the chromosphere at 304 Å (NASA/SDO), red and alive.
  cromosfera(2, 'II', 10),

  /// Ciclo III: the corona at 171 Å (NASA/SDO), golden loops of plasma.
  corona(3, 'III', 65);

  const CicloSolar(this.number, this.numeral, this.level);

  final int number;

  /// How it's written: Ciclo I, II, III.
  final String numeral;

  /// The level of the Controller it opens at.
  final int level;

  bool isOpenAt(int controllerLevel) => controllerLevel >= level;

  /// The deepest Ciclo open at [controllerLevel].
  static CicloSolar latestAt(int controllerLevel) =>
      values.lastWhere((c) => c.isOpenAt(controllerLevel));

  /// The next one to open after [controllerLevel], if any.
  static CicloSolar? nextAfter(int controllerLevel) {
    for (final c in values) {
      if (!c.isOpenAt(controllerLevel)) return c;
    }
    return null;
  }

  static CicloSolar? byName(String? name) {
    for (final c in values) {
      if (c.name == name) return c;
    }
    return null;
  }
}
