import '../entities/game.dart';
import '../sunny/movie.dart';

/// Something finished or seen on this same day of an earlier year: a world
/// or a work, one of the two.
class Memory {
  const Memory.world(Game this.game, this.at, this.years) : movie = null;
  const Memory.work(Movie this.movie, this.at, this.years) : game = null;

  final Game? game;
  final Movie? movie;
  final DateTime at;

  /// How many years ago.
  final int years;

  String get title => game?.title ?? movie!.title;
  double? get rating => game?.rating ?? movie?.rating;
}

/// "Un día como hoy": what each world remembers of today's date.
abstract final class UnDiaComoHoy {
  /// The most Inicio tells of a day.
  static const max = 3;

  /// More than these arriving already done on one day is a library being
  /// brought in (the first steps, a list), not a day's own: it says when
  /// they were written down, not when they were lived.
  static const _broughtFrom = 4;

  static List<Memory> worlds(Iterable<Game> games, DateTime today) {
    final done = [
      for (final g in games)
        if (g.status.isStar)
          if (g.finishedAt case final at?) (of: g, at: at, added: g.addedAt),
    ];
    return _pick([
      for (final d in _lived(done, today))
        Memory.world(d.of, d.at, today.year - d.at.year),
    ]);
  }

  static List<Memory> works(Iterable<Movie> movies, DateTime today) {
    final seen = [
      for (final m in movies)
        if (m.status.isSeen)
          for (final at in m.viewings) (of: m, at: at, added: m.addedAt),
    ];
    return _pick([
      for (final d in _lived(seen, today))
        Memory.work(d.of, d.at, today.year - d.at.year),
    ]);
  }

  /// Whether [at] was this same date, an earlier year. February 29th is
  /// remembered on the 28th when the year has none.
  static bool _sameDate(DateTime at, DateTime today) {
    if (at.year >= today.year || at.month != today.month) return false;
    if (at.day == today.day) return true;
    return at.month == 2 &&
        at.day == 29 &&
        today.day == 28 &&
        DateTime(today.year, 2, 29).month == 3;
  }

  static List<({T of, DateTime at, DateTime added})> _lived<T>(
    List<({T of, DateTime at, DateTime added})> all,
    DateTime today,
  ) {
    final on = [
      for (final d in all)
        if (_sameDate(d.at, today)) d,
    ];
    bool arrived(({T of, DateTime at, DateTime added}) d) =>
        d.at.difference(d.added).abs() < const Duration(seconds: 2);
    // How many came already done, each of those days.
    final brought = <DateTime, int>{};
    DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
    for (final d in on.where(arrived)) {
      brought.update(day(d.at), (n) => n + 1, ifAbsent: () => 1);
    }
    return [
      for (final d in on)
        if (!arrived(d) || brought[day(d.at)]! < _broughtFrom) d,
    ];
  }

  /// The nearest year first and, in it, the best loved; each thing once.
  static List<Memory> _pick(List<Memory> all) {
    all.sort((a, b) {
      final byYear = a.years.compareTo(b.years);
      return byYear != 0 ? byYear : (b.rating ?? 0).compareTo(a.rating ?? 0);
    });
    final told = <String>{};
    return [
      for (final m in all)
        if (told.add(m.game?.id ?? m.movie!.id)) m,
    ].take(max).toList();
  }
}
