import '../entities/game.dart';
import '../logic/library_query.dart' show normalize;

/// Everything a Usurpador can ask of a Controller: their Seron and their
/// library as it is now.
class ControllerProgress {
  ControllerProgress({required this.seron, required List<Game> games}) : games = List.unmodifiable(games);

  final int seron;
  final List<Game> games;

  late final int stars = games.where((g) => g.status.isStar).length;
  late final int completed = games.where((g) => g.status == GameStatus.completo).length;
  late final double totalHours = games.fold(0.0, (sum, g) => sum + g.hours);
  late final double longestWorld = games.fold(0.0, (best, g) => g.hours > best ? g.hours : best);

  int starsIn(String genre) {
    final n = normalize(genre);
    return games.where((g) => g.status.isStar && g.genres.any((x) => normalize(x) == n)).length;
  }
}

enum RequirementKind { seron, estrellas, completos, genero, horas, horasEnUno }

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
  const Requirement.genero(String genre, int n) : this._(RequirementKind.genero, n, genre);

  /// Spend [n] hours across the whole library.
  const Requirement.horas(int n) : this._(RequirementKind.horas, n);

  /// Spend [n] hours in a single game.
  const Requirement.horasEnUno(int n) : this._(RequirementKind.horasEnUno, n);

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
      };

  bool isMet(ControllerProgress p) => current(p) >= target;

  /// 0..1.
  double progress(ControllerProgress p) => target <= 0 ? 1 : (current(p) / target).clamp(0.0, 1.0);

  /// What to do, in the app's words (not the lore's).
  String get label => switch (kind) {
        RequirementKind.seron => 'Junta $target Seron',
        RequirementKind.estrellas => target == 1 ? 'Termina un juego' : 'Termina $target juegos',
        RequirementKind.completos => target == 1 ? 'Saca el 100 % de un juego' : 'Saca el 100 % de $target juegos',
        RequirementKind.genero => target == 1 ? 'Termina un juego de $genre' : 'Termina $target juegos de $genre',
        RequirementKind.horas => 'Suma $target horas en tu biblioteca',
        RequirementKind.horasEnUno => 'Pasa $target horas en un mismo juego',
      };
}
