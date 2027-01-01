import '../entities/game.dart';
import '../entities/game_guide.dart';

/// A game's achievements as its Controller stands: which are theirs, which
/// are still under a veil and which come next.
class LogrosStanding {
  LogrosStanding(this.game, this.guide);
  final Game game;
  final GameGuide guide;

  /// Those of where it's played.
  late final LogrosList list = LogrosList.of(guide, game.platform);

  /// The game's own, without its expansions'.
  late final List<Logro> own = [
    for (final l in list.all)
      if (l.expansion == null) l,
  ];

  /// Where they are on the game's own way: another's numbers say nothing.
  late final int? _at = game.camino?.way == null ? null : game.camino!.at;

  bool got(Logro l) => game.logros.containsKey(l.id);

  bool veiled(Logro l) => !got(l) && l.veiledAt(_at, whole: game.status.isStar);

  /// Of the game's own; the expansions' are counted apart.
  late final int total = own.length;
  late final int have = own.where(got).length;
  bool get all => total > 0 && have == total;

  /// How many of each metal are theirs, and how many there are; empty if not
  /// every one's is known.
  late final Map<LogroTier, (int, int)> tiers = () {
    final out = <LogroTier, (int, int)>{};
    for (final l in own) {
      final t = l.tier;
      if (t == null) return const <LogroTier, (int, int)>{};
      final (a, b) = out[t] ?? (0, 0);
      out[t] = (a + (got(l) ? 1 : 0), b + 1);
    }
    return {for (final t in LogroTier.values) t: ?out[t]};
  }();

  /// At most [most] to go for now: first those the way behind already gave,
  /// then what can be missed, then the rest as they come.
  List<Logro> next([int most = 2]) {
    final left = [
      for (final l in own)
        if (!got(l) && !veiled(l) && l.tier != LogroTier.platino) l,
    ];
    int rank(Logro l) => l.story
        ? 0
        : l.missable
        ? 1
        : 2;
    return [
      for (var r = 0; r < 3; r++)
        for (final l in left)
          if (rank(l) == r) l,
    ].take(most).toList();
  }
}
