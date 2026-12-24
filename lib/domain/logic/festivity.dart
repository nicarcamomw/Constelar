/// The times of the year Constelar knows. Explorar gives each a row of its
/// own while it lasts, Buscar understands them all year, and the sky and
/// the greeting join in on their days.
enum Festivity {
  christmas('christmas'),
  newYear('newyear'),
  valentine('valentine'),
  halloween('halloween');

  const Festivity(this.wire);

  /// How the backend calls it (functions/src/occasion.ts).
  final String wire;

  /// The one people are getting ready for on [day], if any: its films and
  /// games are looked for days before, and hardly the day after.
  static Festivity? at(DateTime day) => switch ((day.month, day.day)) {
    (12, <= 26) => christmas,
    (12, _) || (1, <= 2) => newYear,
    (2, >= 7 && <= 14) => valentine,
    (10, >= 17) || (11, 1) => halloween,
    _ => null,
  };

  /// What the sky does on [day]: rarer than [at], so it stays a treat. The
  /// snow goes on until the year ends; the fireworks are for its two days.
  static Festivity? inTheSky(DateTime day) => switch ((day.month, day.day)) {
    (12, 31) || (1, 1) => newYear,
    (12, _) => christmas,
    (2, 13 || 14) => valentine,
    (10, >= 24) => halloween,
    _ => null,
  };

  /// The one wished in the greeting on [day]: only on its own day (and
  /// Christmas Eve, which is when it's kept in half the world).
  static Festivity? wishedOn(DateTime day) => switch ((day.month, day.day)) {
    (12, 24 || 25) => christmas,
    (1, 1) => newYear,
    (2, 14) => valentine,
    (10, 31) => halloween,
    _ => null,
  };
}
