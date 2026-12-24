import '../entities/game.dart';
import '../logic/festivity.dart';
import '../logic/library_query.dart' show normalize;
import 'travesia.dart';

/// The Travesía each world opens for a festivity, besides the week's and
/// the month's: one in Tsuki and one in Sunny, better paid, for as long as
/// it's in the air ([Festivity.spanAt]).
///
/// What's asked is what the library can tell by itself: a genre that goes
/// with the day, not "a Christmas movie", which no title says of itself.
abstract final class SeasonPlanner {
  static List<Travesia> plan(
    TravesiaPeriod p,
    List<Game> games, {
    required bool sunny,
  }) {
    final festivity = p.festivity;
    if (festivity == null) return const [];
    final (kind, target, reward, genre) = sunny
        ? _sunny(festivity)
        : _tsuki(festivity, games);
    return [
      Travesia(
        id: '${p.keyIn(sunny: sunny)}:0',
        span: p.span,
        kind: kind,
        target: target,
        reward: reward,
        start: p.start,
        end: p.end,
        genre: genre,
      ),
    ];
  }

  static (TravesiaKind, int, int, String?) _sunny(Festivity f) => switch (f) {
    Festivity.christmas => (TravesiaKind.generoSunny, 2, 500, 'familia'),
    Festivity.newYear => (TravesiaKind.peliculas, 3, 500, null),
    Festivity.valentine => (TravesiaKind.generoSunny, 1, 400, 'romance'),
    Festivity.halloween => (TravesiaKind.generoSunny, 3, 700, 'terror'),
  };

  static (TravesiaKind, int, int, String?) _tsuki(
    Festivity f,
    List<Game> games,
  ) => switch (f) {
    Festivity.christmas => (TravesiaKind.horas, 10, 500, null),
    Festivity.newYear => (TravesiaKind.terminar, 1, 600, null),
    Festivity.valentine => (TravesiaKind.dias, 3, 400, null),
    // Finishing a horror game, for who has one to finish; if not, hours of
    // whatever keeps them up.
    Festivity.halloween =>
      games.any(
            (g) =>
                (g.status == GameStatus.jugando ||
                    g.status == GameStatus.pendiente) &&
                g.genres.any((x) => normalize(x) == normalize('Terror')),
          )
          ? (TravesiaKind.genero, 1, 700, 'Terror')
          : (TravesiaKind.horas, 8, 500, null),
  };
}
