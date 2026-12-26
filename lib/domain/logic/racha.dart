import '../entities/game.dart';
import '../sunny/movie.dart';
import 'seron.dart';

/// Tells apart what a world brought when it entered the library (the hours
/// it already had, being already finished) from what the Controller did
/// after: only the latter is progress in a period or a day.
///
/// The [ledger] remembers when each world arrived even after it's deleted,
/// or before the library itself has come down from the cloud; the library
/// knows of one added again.
class ArrivalFilter {
  ArrivalFilter.of(
    Iterable<Game> games, [
    Iterable<SeronEntry> ledger = const [],
  ]) {
    for (final g in games) {
      _add(SeronRules.worldKey(g), g.addedAt);
    }
    for (final e in ledger) {
      if (e.source == SeronSource.mundo) _add(_world(e), e.at);
    }
  }

  final _arrived = <String, List<DateTime>>{};

  void _add(String world, DateTime at) => (_arrived[world] ??= []).add(at);

  static String _world(SeronEntry e) => e.key.substring(e.key.indexOf(':') + 1);

  /// Whether [e] is what its world brought on arrival.
  bool brought(SeronEntry e) =>
      _arrived[_world(e)]?.any(
        (at) => e.at.difference(at).abs() < const Duration(seconds: 2),
      ) ??
      false;
}

/// The calendar day [d] falls on here, as a number: the next day is always
/// one more, also when the clocks change and a day lasts 23 or 25 hours.
int _day(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// When day [n] starts here.
DateTime _dateOf(int n) {
  final d = DateTime.fromMillisecondsSinceEpoch(
    n * Duration.millisecondsPerDay,
    isUtc: true,
  );
  return DateTime(d.year, d.month, d.day);
}

/// The ledger read once for its days with progress (hours in a world, a
/// star, something watched; not what a world brought on arrival), each
/// with the minute its first progress came. The streak, the year's ring
/// and the notices' usual hour all ask the same of it: read once for all.
class ProgressDays {
  /// [arrivals]: what the worlds brought, if it was already read.
  ProgressDays.of(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games, {
    ArrivalFilter? arrivals,
  }) {
    final filter = arrivals ?? ArrivalFilter.of(games, ledger);
    for (final e in ledger) {
      if (!Racha._counts(e, filter)) continue;
      final d = _day(e.at);
      final minute = e.at.hour * 60 + e.at.minute;
      final was = _first[d];
      if (was == null || minute < was) _first[d] = minute;
    }
  }

  /// Each day with progress (see [_day]), and its first minute.
  final _first = <int, int>{};

  /// The days with progress, as numbers: the next day is one more.
  Iterable<int> get days => _first.keys;

  /// The days of [year] with progress, 0 being January 1st.
  Set<int> inYear(int year) {
    final start = _day(DateTime(year));
    final end = _day(DateTime(year + 1));
    return {
      for (final d in _first.keys)
        if (d >= start && d < end) d - start,
    };
  }
}

/// A streak: days in a row with progress in some world (hours, a star, a
/// 100 %) or in Sunny (a movie seen, an episode, a rewatch). Both worlds
/// keep the same flame. It stays alive through today: missing today only
/// breaks it at midnight.
class Racha {
  const Racha({
    required this.length,
    required this.best,
    required this.start,
    required this.today,
    this.paid = const {},
    this.paidSolen = const {},
    this.recent = 0,
  });

  /// Days in a row up to today (or yesterday, if today has nothing yet).
  final int length;

  /// The longest streak ever.
  final int best;

  /// First day of the current streak; null when there's none.
  final DateTime? start;

  /// Whether today already counts.
  final bool today;

  /// The milestones already paid to this streak, in Seron and in Solen.
  final Set<int> paid;
  final Set<int> paidSolen;

  /// The last [week] days, today first: bit `i` is set when the day `i`
  /// days ago had progress.
  final int recent;

  /// How many days [recent] holds.
  static const week = 7;

  /// Whether the day [daysAgo] days back (0 is today) had progress.
  bool activeAgo(int daysAgo) => recent >> daysAgo & 1 == 1;

  static const none = Racha(length: 0, best: 0, start: null, today: false);

  /// Milestones and the Seron each pays, once per streak.
  static const milestones = <int, int>{
    3: 50,
    7: 150,
    14: 300,
    30: 700,
    60: 1500,
    100: 3000,
  };

  /// The next milestone to reach, or null past the last one.
  int? get nextMilestone {
    for (final m in milestones.keys) {
      if (length < m) return m;
    }
    return null;
  }

  /// The milestone already behind (0 before the first one).
  int get lastMilestone {
    var last = 0;
    for (final m in milestones.keys) {
      if (length >= m) last = m;
    }
    return last;
  }

  /// How far the streak is between [lastMilestone] and [nextMilestone],
  /// 0 to 1; 1 past the last one.
  double get toNext {
    final next = nextMilestone;
    if (next == null) return 1;
    final last = lastMilestone;
    return ((length - last) / (next - last)).clamp(0.0, 1.0);
  }

  /// What keeps a streak: progress in a world, or something watched.
  static const _progress = {
    SeronSource.horas,
    SeronSource.estrella,
    SeronSource.completo,
    SeronSource.solenVista,
    SeronSource.solenRevista,
    SeronSource.solenEpisodios,
  };

  /// Whether [e] is a day's progress. What a world brought on arrival
  /// isn't; a movie marked seen is the watching itself.
  static bool _counts(SeronEntry e, ArrivalFilter filter) =>
      _progress.contains(e.source) && (e.source.isSolen || !filter.brought(e));

  /// The days with progress, as dates (midnight, here): what the year's
  /// review lights.
  static Set<DateTime> activeDates(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games, {
    ProgressDays? days,
  }) => {
    for (final d in (days ?? ProgressDays.of(ledger, games)).days) _dateOf(d),
  };

  /// The minute of the day (0..1439) the first progress usually comes:
  /// the middle one of each day's first, over the last [within] days
  /// before today. Null with fewer than [enough] such days: too little to
  /// know a habit by.
  static int? usualMinute(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games,
    DateTime now, {
    int within = 42,
    int enough = 5,
    ProgressDays? days,
  }) {
    final today = _day(now);
    final first = [
      for (final MapEntry(key: d, value: minute)
          in (days ?? ProgressDays.of(ledger, games))._first.entries)
        if (d < today && d >= today - within) minute,
    ];
    if (first.length < enough) return null;
    first.sort();
    return first[first.length ~/ 2];
  }

  /// What lit the day [now] falls on: one spark per work, the latest
  /// first.
  static List<RachaSpark> sparksOf(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games,
    DateTime now,
  ) {
    final filter = ArrivalFilter.of(games, ledger);
    final today = _day(now);
    final lines = [
      for (final e in ledger)
        if (_day(e.at) == today && _counts(e, filter)) e,
    ]..sort((a, b) => b.at.compareTo(a.at));
    final byWork = <(bool, String), _SparkSum>{};
    for (final e in lines) {
      final sum = byWork[(e.source.isSolen, e.title)] ??= _SparkSum();
      sum.what.add(e.source);
      if (e.source == SeronSource.horas) sum.hours += e.amount;
    }
    return [
      for (final MapEntry(key: (sunny, title), value: sum) in byWork.entries)
        RachaSpark(
          title: title,
          sunny: sunny,
          what: sum.what,
          hours: sum.hours / SeronRules.perHour,
        ),
    ];
  }

  /// [days]: the ledger already read for its days, if it was.
  static Racha of(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games,
    DateTime now, {
    ProgressDays? days,
  }) {
    final lit = (days ?? ProgressDays.of(ledger, games))._first;
    final today = _day(now);

    // The longest run anywhere, looked at from the first day of each.
    var best = 0;
    for (final d in lit.keys) {
      if (d > today || lit.containsKey(d - 1)) continue;
      var end = d;
      while (end < today && lit.containsKey(end + 1)) {
        end++;
      }
      if (end - d + 1 > best) best = end - d + 1;
    }
    if (best == 0) return none;

    // The run that reaches today, or yesterday.
    final hasToday = lit.containsKey(today);
    final last = hasToday ? today : today - 1;
    var first = last + 1;
    while (lit.containsKey(first - 1)) {
      first--;
    }
    final length = last - first + 1;
    // By when it was paid, not by the first day it had then: a day that
    // comes later from another phone can move that one.
    Set<int> paidIn(SeronSource source) => {
      if (length > 0)
        for (final e in ledger)
          if (e.source == source && _day(e.at) >= first && _day(e.at) <= today)
            ?int.tryParse(e.key.substring(e.key.lastIndexOf(':') + 1)),
    };
    var recent = 0;
    for (var i = 0; i < week; i++) {
      if (lit.containsKey(today - i)) recent |= 1 << i;
    }
    return Racha(
      length: length,
      best: best,
      start: length == 0 ? null : _dateOf(first),
      today: hasToday,
      recent: recent,
      paid: paidIn(SeronSource.racha),
      paidSolen: paidIn(SeronSource.solenRacha),
    );
  }

  /// The milestones this streak has reached and hasn't been paid, as ledger
  /// credits: each pays once per streak, in Seron (Tsuki) and in Solen
  /// (Sunny) alike.
  List<SeronCredit> credits(DateTime now) {
    if (start == null) return const [];
    final id = '${start!.year}-${start!.month}-${start!.day}';
    return [
      for (final MapEntry(key: days, value: amount) in milestones.entries)
        if (length >= days) ...[
          if (!paid.contains(days))
            SeronCredit(
              key: 'racha:$id:$days',
              source: SeronSource.racha,
              amount: amount,
              title: '$days',
              at: now,
            ),
          if (!paidSolen.contains(days))
            SeronCredit(
              key: 'solenRacha:$id:$days',
              source: SeronSource.solenRacha,
              amount: amount,
              title: '$days',
              at: now,
            ),
        ],
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is Racha &&
      other.length == length &&
      other.best == best &&
      other.start == start &&
      other.today == today &&
      other.recent == recent &&
      other.paid.length == paid.length &&
      other.paid.containsAll(paid) &&
      other.paidSolen.length == paidSolen.length &&
      other.paidSolen.containsAll(paidSolen);

  @override
  int get hashCode => Object.hash(
    length,
    best,
    start,
    today,
    recent,
    Object.hashAllUnordered(paid),
    Object.hashAllUnordered(paidSolen),
  );
}

class _SparkSum {
  final what = <SeronSource>{};
  var hours = 0;
}

/// One work that lit a day, and what was done in it.
class RachaSpark {
  const RachaSpark({
    required this.title,
    required this.sunny,
    required this.what,
    this.hours = 0,
  });

  final String title;

  /// Watched under Sunny; otherwise a world of Tsuki.
  final bool sunny;

  /// The kinds of progress, in the order they came (latest first).
  final Set<SeronSource> what;

  /// Hours added that day, in a world.
  final double hours;
}

/// What could still light a day, one of each world: the world crossed
/// most lately, and the series being watched with episodes left.
({Game? world, Movie? series}) kindlingOf(
  Iterable<Game> games,
  Iterable<Movie> movies,
) {
  Game? world;
  for (final g in games) {
    if (g.status == GameStatus.jugando &&
        (world == null || g.updatedAt.isAfter(world.updatedAt))) {
      world = g;
    }
  }
  Movie? series;
  for (final m in movies) {
    final left = m.episodes == null || m.episodesSeen < m.episodes!;
    if (m.isSeries &&
        m.status == MovieStatus.viendo &&
        left &&
        (series == null || m.updatedAt.isAfter(series.updatedAt))) {
      series = m;
    }
  }
  return (world: world, series: series);
}
