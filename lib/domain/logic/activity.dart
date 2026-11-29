import '../entities/game.dart';
import 'seron.dart';

/// What the Controller actually did, read from the Seron ledger: the hours
/// they added, the worlds they finished or took to 100 %, each with its date.
///
/// What a world brings when it's added (the hours already played, being
/// already finished) isn't something done on that day: those lines carry
/// the world's arrival time and are left out.
abstract final class Activity {
  static const _sources = {SeronSource.horas, SeronSource.estrella, SeronSource.completo};

  static List<SeronEntry> of(Iterable<SeronEntry> ledger, Iterable<Game> games) {
    final arrived = <String, DateTime>{};
    for (final g in games) {
      final k = SeronRules.worldKey(g);
      final known = arrived[k];
      if (known == null || g.addedAt.isBefore(known)) arrived[k] = g.addedAt;
    }
    bool brought(SeronEntry e) {
      final at = arrived[e.key.substring(e.key.indexOf(':') + 1)];
      return at != null && e.at.difference(at).abs() < const Duration(seconds: 2);
    }

    return [
      for (final e in ledger)
        if (_sources.contains(e.source) && !brought(e)) e,
    ];
  }

  /// The local days with something done, without repeats.
  static Set<DateTime> days(Iterable<SeronEntry> activity) => {for (final e in activity) dayOf(e.at)};

  static DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}

/// Days in a row with something done. A streak lives while its last day is
/// today or yesterday (today may still come), and pays Seron at milestones.
class Streak {
  const Streak({required this.current, required this.best, required this.start, required this.activeToday});

  static const none = Streak(current: 0, best: 0, start: null, activeToday: false);

  /// Days in the live streak (0 if it went out).
  final int current;

  /// The longest ever.
  final int best;

  /// The live streak's first day.
  final DateTime? start;
  final bool activeToday;

  /// Milestones, in days, and the Seron each pays.
  static const milestones = {3: 50, 7: 150, 14: 300, 30: 700, 60: 1200, 100: 2000, 365: 6000};

  /// The next milestone ahead, if any.
  int? get nextMilestone {
    for (final m in milestones.keys) {
      if (m > current) return m;
    }
    return null;
  }

  static Streak of(Set<DateTime> days, DateTime now) {
    if (days.isEmpty) return none;
    final sorted = days.toList()..sort();
    // Runs of consecutive days (calendar days, so daylight saving can't split one).
    var best = 1, run = 1;
    var runStart = sorted.first;
    final starts = <DateTime, DateTime>{sorted.first: sorted.first};
    for (var i = 1; i < sorted.length; i++) {
      final prev = sorted[i - 1], day = sorted[i];
      final next = DateTime(prev.year, prev.month, prev.day + 1);
      if (day == next) {
        run++;
      } else {
        run = 1;
        runStart = day;
      }
      starts[day] = runStart;
      if (run > best) best = run;
    }
    final today = Activity.dayOf(now);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final last = sorted.last;
    if (last != today && last != yesterday) return Streak(current: 0, best: best, start: null, activeToday: false);
    final start = starts[last]!;
    var current = 0;
    for (var d = start; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) {
      current++;
    }
    return Streak(current: current, best: best, start: start, activeToday: last == today);
  }

  /// The ledger lines the live streak has earned: one per milestone reached,
  /// keyed by the streak's first day so a new streak pays again.
  List<SeronCredit> credits(DateTime now) {
    final s = start;
    if (s == null) return const [];
    String two(int n) => n.toString().padLeft(2, '0');
    final id = '${s.year}-${two(s.month)}-${two(s.day)}';
    return [
      for (final MapEntry(key: days, value: seron) in milestones.entries)
        if (current >= days)
          SeronCredit(key: 'racha:$id:$days', source: SeronSource.racha, amount: seron, title: '$days', at: now),
    ];
  }
}
