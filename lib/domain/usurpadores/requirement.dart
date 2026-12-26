import '../entities/game.dart';
import '../logic/library_query.dart' show normalize;
import '../sunny/movie.dart';

/// Everything a Usurpador can ask of a Controller: their Seron and their
/// games (those of Tsuki), their Solen and what they've watched (those of
/// Sunny), as they are now.
class ControllerProgress {
  ControllerProgress({
    required this.seron,
    required List<Game> games,
    this.solen = 0,
    List<Movie> movies = const [],
  }) : games = List.unmodifiable(games),
       movies = List.unmodifiable(movies);

  final int seron;
  final List<Game> games;
  final int solen;
  final List<Movie> movies;

  late final int stars = games.where((g) => g.status.isStar).length;
  late final int completed = games
      .where((g) => g.status == GameStatus.completo)
      .length;
  late final double totalHours = games.fold(0.0, (sum, g) => sum + g.hours);
  late final double longestWorld = games.fold(
    0.0,
    (best, g) => g.hours > best ? g.hours : best,
  );

  int starsIn(String genre) {
    final n = normalize(genre);
    return games
        .where((g) => g.status.isStar && g.genres.any((x) => normalize(x) == n))
        .length;
  }

  /// Movies and series seen to the end.
  late final int seen = movies.where((m) => m.status.isSeen).length;
  late final int seriesSeen = movies
      .where((m) => m.isSeries && m.status.isSeen)
      .length;
  late final int hoursWatched =
      movies.fold(0, (sum, m) => sum + m.minutesWatched) ~/ 60;

  /// [genre] as Sunny's genres are kept (`movieGenreName`).
  int seenIn(String genre) =>
      movies.where((m) => m.status.isSeen && m.genres.contains(genre)).length;
}

enum RequirementKind {
  seron,
  estrellas,
  completos,
  genero,
  horas,
  horasEnUno,
  solen,
  vistas,
  generoVisto,
  series,
  horasVistas;

  /// Counted in Seron or in Solen, whose amounts are written their own way.
  bool get isEnergy => this == seron || this == solen;

  /// Asked for in Sunny, with movies and series.
  bool get isSunny => index >= solen.index;
}

/// One thing a Usurpador asks for. All of a Usurpador's requirements must
/// hold at once to earn them.
class Requirement {
  const Requirement._(this.kind, this.target, [this.genre]);

  /// Gather [n] Seron.
  const Requirement.seron(int n) : this._(RequirementKind.seron, n);

  /// Finish [n] games (100 % counts).
  const Requirement.estrellas(int n) : this._(RequirementKind.estrellas, n);

  /// Take [n] games to 100 %.
  const Requirement.completos(int n) : this._(RequirementKind.completos, n);

  /// Finish [n] games of [genre] (one of Catalog.genres).
  const Requirement.genero(String genre, int n)
    : this._(RequirementKind.genero, n, genre);

  /// Spend [n] hours across the whole library.
  const Requirement.horas(int n) : this._(RequirementKind.horas, n);

  /// Spend [n] hours in a single game.
  const Requirement.horasEnUno(int n) : this._(RequirementKind.horasEnUno, n);

  /// Gather [n] Solen.
  const Requirement.solen(int n) : this._(RequirementKind.solen, n);

  /// See [n] movies or series to the end.
  const Requirement.vistas(int n) : this._(RequirementKind.vistas, n);

  /// See [n] of [genre], as Sunny's genres are kept.
  const Requirement.generoVisto(String genre, int n)
    : this._(RequirementKind.generoVisto, n, genre);

  /// Finish [n] series.
  const Requirement.series(int n) : this._(RequirementKind.series, n);

  /// Watch for [n] hours, everything together.
  const Requirement.horasVistas(int n) : this._(RequirementKind.horasVistas, n);

  final RequirementKind kind;
  final int target;
  final String? genre;

  /// How far the Controller is, in the requirement's own unit.
  int current(ControllerProgress p) => switch (kind) {
    RequirementKind.seron => p.seron,
    RequirementKind.estrellas => p.stars,
    RequirementKind.completos => p.completed,
    RequirementKind.genero => p.starsIn(genre!),
    RequirementKind.horas => p.totalHours.floor(),
    RequirementKind.horasEnUno => p.longestWorld.floor(),
    RequirementKind.solen => p.solen,
    RequirementKind.vistas => p.seen,
    RequirementKind.generoVisto => p.seenIn(genre!),
    RequirementKind.series => p.seriesSeen,
    RequirementKind.horasVistas => p.hoursWatched,
  };

  bool isMet(ControllerProgress p) => current(p) >= target;

  /// 0..1.
  double progress(ControllerProgress p) =>
      target <= 0 ? 1 : (current(p) / target).clamp(0.0, 1.0);
}
