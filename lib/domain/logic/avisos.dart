import '../entities/game.dart';
import '../sunny/movie.dart';
import 'estrenos.dart';

/// One phone notice to schedule: an awaited game's launch day, or a
/// followed series' next episode. Words are added when it's scheduled, in
/// the language the app speaks.
class Aviso {
  const Aviso({
    required this.kind,
    required this.key,
    required this.title,
    required this.at,
    required this.route,
  });

  final EstrenoKind kind;

  /// Unique per release (a series' each episode its own).
  final String key;

  /// The game's or the series' title.
  final String title;

  /// When the phone shows it (local time).
  final DateTime at;

  /// Where a tap on it leads.
  final String route;

  /// A stable notification id for [key] (FNV-1a, 31 bits).
  int get id {
    var h = 0x811c9dc5;
    for (final c in key.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h & 0x7fffffff;
  }
}

/// The hour of the day a launch is announced: games at 10, episodes at
/// noon (streaming episodes are usually up by then).
const gameNoticeHour = 10;
const episodeNoticeHour = 12;

/// At most this many notices wait at once (Android keeps a limited number).
const maxAvisos = 40;

/// Notices for what's still to come, soonest first: pending games with a
/// launch day ahead, followed series with an announced next episode.
List<Aviso> planAvisos({
  required List<Game> games,
  required List<Movie> movies,
  required ReleaseCache cache,
  required DateTime now,
}) {
  final out =
      <Aviso>[
          for (final g in games)
            if (g.status == GameStatus.pendiente)
              if (cache.forGame(g)?.date case final date?)
                Aviso(
                  kind: EstrenoKind.game,
                  key: 'g:${g.id}',
                  title: g.title,
                  at: DateTime(date.year, date.month, date.day, gameNoticeHour),
                  route: '/juego/${g.id}',
                ),
          for (final m in movies)
            if (isFollowed(m))
              if (cache.forSeries(m)?.next case final next?)
                Aviso(
                  kind: EstrenoKind.episode,
                  key: '${m.id}@${next.year}-${next.month}-${next.day}',
                  title: m.title,
                  at: DateTime(
                    next.year,
                    next.month,
                    next.day,
                    episodeNoticeHour,
                  ),
                  route: '/pelicula/${Uri.encodeComponent(m.id)}',
                ),
        ].where((a) => a.at.isAfter(now)).toList()
        ..sort((a, b) => a.at.compareTo(b.at));
  return out.take(maxAvisos).toList();
}
