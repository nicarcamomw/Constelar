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
  if (extras != null && game.hours < extras && (main == null || extras > main)) {
    return (hours: _round(extras - game.hours), extras: true);
  }
  return null;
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
