import '../entities/game.dart';
import '../sunny/movie.dart';
import 'estrenos.dart';
import 'racha.dart';

/// What a phone notice tells.
enum AvisoKind {
  /// An awaited game's launch day.
  game,

  /// A followed series' next episode.
  episode,

  /// A streak that goes out at midnight.
  racha,
}

/// One phone notice to schedule. Words are added when it's scheduled, in the
/// language the app speaks.
class Aviso {
  const Aviso({
    required this.kind,
    required this.key,
    required this.title,
    required this.at,
    required this.route,
    this.days = 0,
  });

  final AvisoKind kind;

  /// Unique per release (a series' each episode its own); the streak has one.
  final String key;

  /// The game's or the series' title; none for the streak.
  final String title;

  /// When the phone shows it (local time).
  final DateTime at;

  /// Where a tap on it leads.
  final String route;

  /// How long the streak is.
  final int days;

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

/// The hour the streak calls, when the day is still empty: three before it
/// goes out.
const rachaNoticeHour = 21;

/// A streak shorter than this goes out quietly.
const rachaNoticeFrom = 2;

/// The notice of a streak about to go out: tonight if today is still empty,
/// tomorrow night if today already counts. Once the day counts it's planned
/// again for the next, so it only shows on a day that's being missed.
Aviso? planRachaAviso(Racha racha, DateTime now) {
  if (racha.length < rachaNoticeFrom) return null;
  final at = DateTime(
    now.year,
    now.month,
    now.day + (racha.today ? 1 : 0),
    rachaNoticeHour,
  );
  if (!at.isAfter(now)) return null;
  return Aviso(
    kind: AvisoKind.racha,
    key: 'racha',
    title: '',
    at: at,
    route: '/inicio',
    days: racha.length,
  );
}

/// At most this many notices wait at once (Android keeps a limited number).
const maxAvisos = 40;

/// Notices for what's still to come, soonest first: pending games with a
/// launch day ahead, followed series with an announced next episode, and the
/// streak, if it's about to go out.
List<Aviso> planAvisos({
  required List<Game> games,
  required List<Movie> movies,
  required ReleaseCache cache,
  required DateTime now,
  Racha racha = Racha.none,
}) {
  final out =
      <Aviso>[
          ?planRachaAviso(racha, now),
          for (final g in games)
            if (g.status == GameStatus.pendiente)
              if (cache.forGame(g)?.date case final date?)
                Aviso(
                  kind: AvisoKind.game,
                  key: 'g:${g.id}',
                  title: g.title,
                  at: DateTime(date.year, date.month, date.day, gameNoticeHour),
                  route: '/juego/${g.id}',
                ),
          for (final m in movies)
            if (isFollowed(m))
              if (cache.forSeries(m)?.next case final next?)
                Aviso(
                  kind: AvisoKind.episode,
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
