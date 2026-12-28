import '../entities/game.dart';
import '../sunny/movie.dart';
import '../travesias/travesia.dart';
import 'estrenos.dart';
import 'racha.dart';
import 'release_day.dart';

/// What a phone notice tells.
enum AvisoKind {
  /// An awaited game's launch day.
  game,

  /// A followed series' next episode.
  episode,

  /// A streak that goes out at midnight.
  racha,

  /// A Travesía a step from done, on its last day.
  travesia,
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
    this.racha,
    this.travesia,
    this.progress = 0,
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

  /// What a streak's notice says, beyond its length; null for releases.
  final RachaCall? racha;

  /// The Travesía about to end, and how far it has come.
  final Travesia? travesia;
  final int progress;

  /// Everything the notice shows: when it changes, it's scheduled again.
  String get signature =>
      '$key=${at.toIso8601String()}x$days|$title${racha?.signature ?? ''}'
      '${travesia == null ? '' : '${travesia!.id}:$progress'}';

  /// A stable notification id for [key] (FNV-1a, 31 bits).
  int get id => idOf(key);

  static int idOf(String key) {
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

/// The hour the streak calls when nothing is known of the habit yet.
const rachaNoticeHour = 21;

/// The streak never calls before this (the day is still young) nor after
/// [rachaNoticeLatest] (there must be time to light it).
const rachaNoticeEarliest = 18 * 60;
const rachaNoticeLatest = 21 * 60 + 30;

/// The last call, for a streak worth it: an hour before midnight.
const rachaLastCallMinute = 23 * 60;
const rachaLastCallFrom = 7;

/// A streak shorter than this goes out quietly.
const rachaNoticeFrom = 2;

/// The minute of the day the streak calls: an hour after the day usually
/// lights ([usual], see Racha.usualMinute), on a quarter, between
/// [rachaNoticeEarliest] and [rachaNoticeLatest]; at [rachaNoticeHour]
/// with no habit known.
int rachaNoticeMinute(int? usual) {
  if (usual == null) return rachaNoticeHour * 60;
  final at = ((usual + 60) / 15).round() * 15;
  return at.clamp(rachaNoticeEarliest, rachaNoticeLatest);
}

/// What a streak's call says, beyond its length.
class RachaCall {
  const RachaCall({
    this.last = false,
    this.best = false,
    this.milestone,
    this.worldId,
    this.worldTitle,
    this.seriesId,
    this.seriesTitle,
  });

  /// The last call of the day, an hour before midnight.
  final bool last;

  /// It's the longest streak there has been.
  final bool best;

  /// The milestone lighting this day reaches; null if it reaches none.
  final int? milestone;

  /// The world crossed most lately and the series being watched: what
  /// lights the day in one step, right from the notice.
  final String? worldId, worldTitle, seriesId, seriesTitle;

  String get signature =>
      '${last ? 'L' : ''}${best ? 'B' : ''}${milestone ?? ''}'
      '|$worldId|$worldTitle|$seriesId|$seriesTitle';
}

/// A day as the streak's calls name it: 2026-12-14.
String rachaDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The keys of the streak's calls on [day] (see [rachaDay]): its own, so
/// taking back one night's (the day lit, here or on another phone) never
/// touches the next one's.
List<String> rachaKeysOn(String day) => ['racha@$day', 'racha:ultima@$day'];

/// The streak's calls on a day that's being missed: one at the hour the day
/// usually lights (an hour after, see [rachaNoticeMinute]), and for a long
/// streak a last one an hour before midnight. Tonight if today is still
/// empty, tomorrow night if today already counts: once the day counts
/// they're planned again for the next, so they only show on a day that's
/// being missed.
List<Aviso> planRachaAvisos(
  Racha racha,
  DateTime now, {
  int? usualMinute,
  Game? world,
  Movie? series,
}) {
  if (racha.length < rachaNoticeFrom) return const [];
  final day = DateTime(now.year, now.month, now.day + (racha.today ? 1 : 0));
  // What the streak will be if this day lights.
  final next = racha.length + 1;
  final keys = rachaKeysOn(rachaDay(day));
  Aviso call(String key, int minute, {bool last = false}) => Aviso(
    kind: AvisoKind.racha,
    key: key,
    title: '',
    at: DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60),
    route: '/inicio',
    days: racha.length,
    racha: RachaCall(
      last: last,
      best: racha.length >= racha.best && racha.length >= 3,
      milestone: Racha.milestones.containsKey(next) ? next : null,
      worldId: world?.id,
      worldTitle: world?.title,
      seriesId: series?.id,
      seriesTitle: series?.title,
    ),
  );
  return [
    call(keys.first, rachaNoticeMinute(usualMinute)),
    if (racha.length >= rachaLastCallFrom)
      call(keys.last, rachaLastCallMinute, last: true),
  ].where((a) => a.at.isAfter(now)).toList();
}

/// The first of [planRachaAvisos]: the call at its hour.
Aviso? planRachaAviso(Racha racha, DateTime now, {int? usualMinute}) {
  final calls = planRachaAvisos(racha, now, usualMinute: usualMinute);
  return calls.isEmpty || calls.first.racha!.last ? null : calls.first;
}

/// The hour a Travesía's last day is told: a whole afternoon left for it.
const travesiaNoticeHour = 11;

/// Whether one more day can do what [t] still asks: a few hours, a day
/// with something in it, a movie. Finishing a world or a series isn't an
/// afternoon's: that one ends quietly, and so does one hardly begun.
bool travesiaInReach(Travesia t, int progress) {
  final left = t.target - progress;
  if (t.isDone || left <= 0 || (progress == 0 && t.target > 1)) return false;
  return switch (t.kind) {
    TravesiaKind.horas || TravesiaKind.horasSunny => left <= 4,
    TravesiaKind.dias ||
    TravesiaKind.diasSunny ||
    TravesiaKind.peliculas ||
    TravesiaKind.generoSunny ||
    TravesiaKind.guardada ||
    TravesiaKind.clasico => left == 1,
    TravesiaKind.terminar ||
    TravesiaKind.completar ||
    TravesiaKind.genero ||
    TravesiaKind.serie => false,
  };
}

/// The last call of the Travesías on now ([live], with how far each has
/// come): on their last day, one for all that end together, the nearest to
/// done (the best paid, if they're even).
List<Aviso> planTravesiaAvisos(
  Iterable<({Travesia travesia, int progress})> live,
  DateTime now,
) {
  final best = <DateTime, ({Travesia travesia, int progress})>{};
  double done(({Travesia travesia, int progress}) l) =>
      l.progress / l.travesia.target;
  for (final l in live) {
    if (!travesiaInReach(l.travesia, l.progress)) continue;
    final had = best[l.travesia.end];
    if (had == null ||
        done(l) > done(had) ||
        (done(l) == done(had) && l.travesia.reward > had.travesia.reward)) {
      best[l.travesia.end] = l;
    }
  }
  return [
    for (final MapEntry(key: end, value: l) in best.entries)
      Aviso(
        kind: AvisoKind.travesia,
        key: 'travesia@${rachaDay(end)}',
        title: '',
        at: DateTime(end.year, end.month, end.day - 1, travesiaNoticeHour),
        route: '/travesias?mundo=${l.travesia.isSunny ? 'sunny' : 'tsuki'}',
        travesia: l.travesia,
        progress: l.progress,
      ),
  ].where((a) => a.at.isAfter(now)).toList();
}

/// At most this many notices wait at once (Android keeps a limited number).
const maxAvisos = 40;

/// Notices for what's still to come, soonest first: pending games with a
/// launch day ahead, followed series with an announced next episode, the
/// streak, if it's about to go out, and the Travesías about to end.
List<Aviso> planAvisos({
  required List<Game> games,
  required List<Movie> movies,
  required ReleaseCache cache,
  required DateTime now,
  Racha racha = Racha.none,
  int? usualMinute,
  Iterable<({Travesia travesia, int progress})> travesias = const [],
}) {
  final kindling = kindlingOf(games, movies);
  final out =
      <Aviso>[
          ...planRachaAvisos(
            racha,
            now,
            usualMinute: usualMinute,
            world: kindling.world,
            series: kindling.series,
          ),
          ...planTravesiaAvisos(travesias, now),
          for (final g in games)
            if (g.status == GameStatus.pendiente)
              // Only its year known, the last day of it is no launch.
              if (cache.forGame(g) case ReleaseInfo(
                :final date?,
                gameDay: DatePrecision.day,
              ))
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
