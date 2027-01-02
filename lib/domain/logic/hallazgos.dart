import '../entities/game.dart';
import '../entities/game_guide.dart';

/// What there's to find in a world as its Controller stands.
class HallazgosStanding {
  HallazgosStanding(this.game, this.guide);
  final Game game;
  final GameGuide guide;

  List<Hallazgo> of(HallazgoKind kind) => [
    for (final f in guide.finds)
      if (f.kind == kind) f,
  ];

  /// How many of [f] are theirs; a list that shrank doesn't leave more than
  /// there are.
  int have(Hallazgo f) => (game.hallados[f.id] ?? 0).clamp(0, f.count);
  bool got(Hallazgo f) => have(f) == f.count;

  /// Of each kind it has: how many are theirs, and how many there are.
  late final Map<HallazgoKind, (int, int)> counts = () {
    final out = <HallazgoKind, (int, int)>{};
    for (final f in guide.finds) {
      final (a, b) = out[f.kind] ?? (0, 0);
      out[f.kind] = (a + have(f), b + f.count);
    }
    return out;
  }();
}
