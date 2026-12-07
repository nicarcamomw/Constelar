import '../entities/game.dart';
import 'seron.dart';

/// Tells apart what a world brought when it entered the library (the hours
/// it already had, being already finished) from what the Controller did
/// after: only the latter is progress in a period or a day.
class ArrivalFilter {
  ArrivalFilter.of(Iterable<Game> games) {
    for (final g in games) {
      final k = SeronRules.worldKey(g);
      final known = _arrived[k];
      if (known == null || g.addedAt.isBefore(known)) _arrived[k] = g.addedAt;
    }
  }

  final _arrived = <String, DateTime>{};

  /// Whether [e] is what its world brought on arrival.
  bool brought(SeronEntry e) {
    final at = _arrived[e.key.substring(e.key.indexOf(':') + 1)];
    return at != null && e.at.difference(at).abs() < const Duration(seconds: 2);
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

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
  });

  /// Days in a row up to today (or yesterday, if today has nothing yet).
  final int length;

  /// The longest streak ever.
  final int best;

  /// First day of the current streak; null when there's none.
  final DateTime? start;

  /// Whether today already counts.
  final bool today;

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

  /// Days with progress, from the ledger.
  static Set<DateTime> activeDays(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games,
  ) {
    final filter = ArrivalFilter.of(games);
    const progress = {
      SeronSource.horas,
      SeronSource.estrella,
      SeronSource.completo,
      SeronSource.solenVista,
      SeronSource.solenRevista,
      SeronSource.solenEpisodios,
    };
    return {
      for (final e in ledger)
        // What a world brought on arrival isn't progress; a movie marked
        // seen is the watching itself.
        if (progress.contains(e.source) &&
            (e.source.isSolen || !filter.brought(e)))
          _day(e.at),
    };
  }

  static Racha of(
    Iterable<SeronEntry> ledger,
    Iterable<Game> games,
    DateTime now,
  ) {
    final days = activeDays(ledger, games);
    if (days.isEmpty) return none;
    final today = _day(now);
    final sorted = days.where((d) => !d.isAfter(today)).toList()..sort();

    // The longest run anywhere.
    var best = 0, run = 0;
    DateTime? prev;
    for (final d in sorted) {
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }

    // The run that reaches today, or yesterday.
    final hasToday = days.contains(today);
    var cursor = hasToday ? today : today.subtract(const Duration(days: 1));
    var length = 0;
    while (days.contains(cursor)) {
      length++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    final start = length == 0
        ? null
        : DateTime(cursor.year, cursor.month, cursor.day + 1);
    return Racha(length: length, best: best, start: start, today: hasToday);
  }

  /// The milestones this streak has reached, as ledger credits. A streak is
  /// known by its first day, so each milestone pays once per streak.
  List<SeronCredit> credits(DateTime now) {
    if (start == null) return const [];
    final id = '${start!.year}-${start!.month}-${start!.day}';
    return [
      for (final MapEntry(key: days, value: seron) in milestones.entries)
        if (length >= days)
          SeronCredit(
            key: 'racha:$id:$days',
            source: SeronSource.racha,
            amount: seron,
            title: '$days',
            at: now,
          ),
    ];
  }
}
