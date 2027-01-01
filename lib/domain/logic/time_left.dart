import '../entities/game.dart';
import '../entities/game_result.dart';

/// How much of a world is still ahead: its story, or past it, the story
/// with its extras.
typedef TimeLeft = ({double hours, bool extras});

/// What's still ahead of [game] by IGDB's [time]: the story's hours not yet
/// played, or (past the story) those of the story with extras. Null when
/// nobody reported its time, or the Controller already went past it all.
TimeLeft? timeLeft(Game game, TimeToBeat? time) {
  if (time == null) return null;
  final main = time.main;
  if (main != null && game.hours < main) {
    return (hours: _round(main - game.hours), extras: false);
  }
  final extras = time.extras;
  if (extras != null &&
      game.hours < extras &&
      (main == null || extras > main)) {
    return (hours: _round(extras - game.hours), extras: true);
  }
  return null;
}

/// What's left of a world under way at the pace it's being played: the
/// hours it took to get this far, for what's still ahead. Null too early to
/// tell, or with nothing ahead.
double? paceLeft(Game game) {
  final p = game.progress;
  if (game.status.isStar || p < 10 || p >= 100 || game.hours <= 0) return null;
  return _round(game.hours * (100 - p) / p);
}

/// The story's hours still ahead, for ordering: the shortest first. Null
/// when unknown.
double? storyLeft(Game game, TimeToBeat? time) {
  final main = time?.main ?? time?.extras;
  if (main == null) return null;
  return main > game.hours ? main - game.hours : 0;
}

/// Half hours under ten, whole hours past it: "~2,5 h", "~14 h".
double _round(double h) =>
    h < 10 ? (h * 2).ceilToDouble() / 2 : h.ceilToDouble();

/// What's still ahead in the whole library: the stories left of the worlds
/// under way and waiting, by IGDB's [times]; [worlds] counts those known,
/// [shortest] is the waiting world that takes least.
typedef Ahead = ({
  double hours,
  int worlds,
  Game? shortest,
  double? shortestHours,
});

Ahead aheadOf(Iterable<Game> games, Map<int, TimeToBeat> times) {
  var hours = 0.0;
  var worlds = 0;
  Game? shortest;
  double? least;
  for (final g in games) {
    if (g.status != GameStatus.jugando && g.status != GameStatus.pendiente) {
      continue;
    }
    final left = storyLeft(g, times[g.igdbId ?? -1]);
    if (left == null || left <= 0) continue;
    hours += left;
    worlds++;
    if (g.status == GameStatus.pendiente && (least == null || left < least)) {
      least = left;
      shortest = g;
    }
  }
  return (
    hours: hours.ceilToDouble(),
    worlds: worlds,
    shortest: shortest,
    shortestHours: least == null ? null : _round(least),
  );
}
