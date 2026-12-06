/// The two halves of Constelar. Stored by [name]: never rename one.
enum Ambiente {
  /// Tsuki, the bright moon: video games.
  tsuki,

  /// Sunny, the solar planet: movies.
  sunny;

  /// The other one: what the switch turns to.
  Ambiente get other => this == tsuki ? sunny : tsuki;

  static Ambiente byName(String? name) =>
      values.firstWhere((a) => a.name == name, orElse: () => tsuki);
}
