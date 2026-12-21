import '../entities/game.dart';
import '../logic/racha.dart';
import '../logic/seron.dart';
import '../sunny/movie.dart';

/// A world crossed this week, and the hours it got.
typedef WeekWorld = ({Game game, double hours});

/// One ambiente's week, from Monday to Sunday: only what the library and
/// the ledger really know.
class WeekSide {
  const WeekSide({
    required this.days,
    required this.hours,
    required this.energy,
    required this.done,
    required this.worlds,
    required this.seen,
  });

  /// The days with progress here, 0 being Monday.
  final Set<int> days;

  /// Hours crossing worlds (Tsuki) or watching (Sunny).
  final double hours;

  /// Seron (Tsuki) or Solen (Sunny) gathered.
  final int energy;

  /// Worlds that became stars (Tsuki); movies seen and series finished
  /// (Sunny). In the order they were.
  final int done;

  /// Tsuki: the worlds crossed, the most hours first.
  final List<WeekWorld> worlds;

  /// Tsuki: the worlds that became stars; Sunny: what was seen or
  /// finished. In the order they were.
  final List<Object> seen;

  bool get isEmpty => days.isEmpty && done == 0 && hours < 0.5;

  static const empty = WeekSide(
    days: {},
    hours: 0,
    energy: 0,
    done: 0,
    worlds: [],
    seen: [],
  );
}

/// Tu semana: what each ambiente lit from Monday to Sunday, shown on
/// Sunday afternoon (see [shownAt]) next to the week before.
class WeekReview {
  const WeekReview({
    required this.start,
    required this.tsuki,
    required this.sunny,
  });

  /// Monday, at midnight here.
  final DateTime start;
  final WeekSide tsuki;
  final WeekSide sunny;

  /// The Monday that starts the week [now] is in.
  static DateTime weekOf(DateTime now) =>
      DateTime(now.year, now.month, now.day - (now.weekday - DateTime.monday));

  /// Whether Inicio offers it at [now]: Sunday, from 15:00 to midnight.
  static bool shownAt(DateTime now) =>
      now.weekday == DateTime.sunday && now.hour >= 15;

  /// What a day's progress is: hours, a star, a 100 % (not what a world
  /// brought on arriving); something seen, an episode.
  static const _progress = {
    SeronSource.horas,
    SeronSource.estrella,
    SeronSource.completo,
    SeronSource.solenVista,
    SeronSource.solenRevista,
    SeronSource.solenEpisodios,
  };

  static WeekReview of({
    required DateTime start,
    required Iterable<Game> games,
    required Iterable<Movie> movies,
    required Iterable<SeronEntry> ledger,
  }) {
    final end = DateTime(start.year, start.month, start.day + 7);
    bool inWeek(DateTime d) => !d.isBefore(start) && d.isBefore(end);
    // Days by the calendar, not by 24 hours: a clock change doesn't move
    // Sunday into Monday.
    int dayOf(DateTime d) => DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;

    final arrivals = ArrivalFilter.of(games, ledger);
    final tsukiDays = <int>{}, sunnyDays = <int>{};
    final hoursByWorld = <String, double>{};
    var seron = 0, solen = 0, episodeMinutes = 0;
    for (final e in ledger) {
      if (!inWeek(e.at)) continue;
      if (e.source.isSolen) {
        solen += e.amount;
        if (e.source == SeronSource.solenEpisodios) episodeMinutes += e.amount;
        if (_progress.contains(e.source)) sunnyDays.add(dayOf(e.at));
        continue;
      }
      seron += e.amount;
      if (arrivals.brought(e)) continue;
      if (_progress.contains(e.source)) tsukiDays.add(dayOf(e.at));
      if (e.source == SeronSource.horas) {
        final world = e.key.substring(e.key.indexOf(':') + 1);
        hoursByWorld[world] =
            (hoursByWorld[world] ?? 0) + e.amount / SeronRules.perHour;
      }
    }

    final byKey = {for (final g in games) SeronRules.worldKey(g): g};
    final worlds = <WeekWorld>[
      for (final MapEntry(:key, :value) in hoursByWorld.entries)
        if (byKey[key] case final g?) (game: g, hours: value),
    ]..sort((a, b) => b.hours.compareTo(a.hours));
    final stars = [
      for (final g in games)
        if (g.status.isStar && g.finishedAt != null && inWeek(g.finishedAt!)) g,
    ]..sort((a, b) => a.finishedAt!.compareTo(b.finishedAt!));

    final seen = <(DateTime, Movie)>[];
    var movieMinutes = 0;
    for (final m in movies) {
      if (m.isSeries) {
        final at = m.seenAt;
        if (m.status.isSeen && at != null && inWeek(at)) seen.add((at, m));
        continue;
      }
      final views = [
        for (final v in m.viewings)
          if (inWeek(v)) v,
      ];
      if (views.isEmpty) continue;
      movieMinutes += (m.runtime ?? 0) * views.length;
      seen.add((views.first, m));
    }
    seen.sort((a, b) => a.$1.compareTo(b.$1));

    return WeekReview(
      start: start,
      tsuki: WeekSide(
        days: tsukiDays,
        hours: hoursByWorld.values.fold(0.0, (a, b) => a + b),
        energy: seron,
        done: stars.length,
        worlds: worlds,
        seen: stars,
      ),
      sunny: WeekSide(
        days: sunnyDays,
        hours: (movieMinutes + episodeMinutes) / 60,
        energy: solen,
        done: seen.length,
        worlds: const [],
        seen: [for (final (_, m) in seen) m],
      ),
    );
  }
}

/// The week's light in Tsuki: the best rated star, else the first; with no
/// star, the world with the most hours.
Game? weekHighlightWorld(WeekSide s) {
  final stars = s.seen.whereType<Game>().toList();
  if (stars.isNotEmpty) {
    final rated = stars.where((g) => g.rating != null).toList()
      ..sort((a, b) => b.rating!.compareTo(a.rating!));
    return rated.firstOrNull ?? stars.first;
  }
  return s.worlds.firstOrNull?.game;
}

/// The week's light in Sunny: the best rated of what was seen, else the
/// last seen.
Movie? weekHighlightWork(WeekSide s) {
  final seen = s.seen.whereType<Movie>().toList();
  if (seen.isEmpty) return null;
  final rated = seen.where((m) => m.rating != null).toList()
    ..sort((a, b) => b.rating!.compareTo(a.rating!));
  return rated.firstOrNull ?? seen.last;
}
