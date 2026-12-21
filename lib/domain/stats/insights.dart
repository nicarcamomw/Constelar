import '../entities/game.dart';
import '../logic/seron.dart';

/// One bar: a label and its value.
class Bar {
  const Bar(this.label, this.value);
  final String label;
  final double value;

  @override
  bool operator ==(Object other) =>
      other is Bar && other.label == label && other.value == value;
  @override
  int get hashCode => Object.hash(label, value);
  @override
  String toString() => 'Bar($label, $value)';
}

/// The Controller's library, read as numbers. Opens with [seron] Seron.
class Insights {
  /// Bar labels that aren't a genre or a platform (the app words them).
  static const others = 'Otros';
  static const noPlatform = 'Sin plataforma';

  const Insights({
    required this.worlds,
    required this.stars,
    required this.hours,
    required this.finishRate,
    required this.hoursByGenre,
    required this.starsByMonth,
    required this.platforms,
    required this.statuses,
    required this.averageRating,
    required this.longest,
    required this.seronBySource,
    this.favorite,
  });

  /// Seron needed to open the stats.
  static const seron = 2000;

  static bool unlockedAt(int seronTotal) => seronTotal >= seron;

  final int worlds;
  final int stars;
  final double hours;

  /// Of the worlds started (everything but pending), how many are stars. 0..1.
  final double finishRate;

  /// Hours by constellation, most first; a world counts in each of its genres.
  final List<Bar> hoursByGenre;

  /// Stars per month, the last 12 months, oldest first. Label: "2026-11".
  final List<Bar> starsByMonth;

  /// Worlds per platform, most first.
  final List<Bar> platforms;

  /// Worlds per status, in the statuses' own order.
  final Map<GameStatus, int> statuses;

  /// 1..5, or null with nothing rated.
  final double? averageRating;

  /// The world with the most hours; null with none.
  final Game? longest;

  /// The best rated world (the one lived longest among equals); null with
  /// none rated.
  final Game? favorite;

  /// Seron per source, most first (from the ledger).
  final List<(SeronSource, int)> seronBySource;

  static const _maxGenres = 6;

  static Insights of(
    List<Game> games,
    Iterable<SeronEntry> ledger,
    DateTime now,
  ) {
    final statuses = {for (final s in GameStatus.values) s: 0};
    var hours = 0.0;
    final genreHours = <String, double>{};
    final platforms = <String, int>{};
    final ratings = <double>[];
    Game? longest;
    Game? favorite;
    for (final g in games) {
      statuses[g.status] = statuses[g.status]! + 1;
      hours += g.hours;
      for (final genre in g.genres) {
        genreHours[genre] = (genreHours[genre] ?? 0) + g.hours;
      }
      final p = g.platform ?? noPlatform;
      platforms[p] = (platforms[p] ?? 0) + 1;
      if (g.rating case final r?) {
        ratings.add(r);
        final best = favorite?.rating;
        if (best == null ||
            r > best ||
            (r == best && g.hours > favorite!.hours)) {
          favorite = g;
        }
      }
      if (g.hours > 0 && (longest == null || g.hours > longest.hours)) {
        longest = g;
      }
    }

    final stars =
        statuses[GameStatus.terminado]! + statuses[GameStatus.completo]!;
    final started = games.length - statuses[GameStatus.pendiente]!;

    // Genres: the top ones, the rest folded into "Otros".
    final byHours = genreHours.entries.where((e) => e.value > 0).toList()
      ..sort(
        (a, b) => b.value != a.value
            ? b.value.compareTo(a.value)
            : a.key.compareTo(b.key),
      );
    final genres = [
      for (final e in byHours.take(_maxGenres)) Bar(e.key, e.value),
    ];
    final rest = byHours.skip(_maxGenres).fold(0.0, (s, e) => s + e.value);
    if (rest > 0) genres.add(Bar(others, rest));

    // The last 12 months, this one included.
    final months = [
      for (var i = 11; i >= 0; i--) DateTime(now.year, now.month - i),
    ];
    String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
    final perMonth = {for (final m in months) key(m): 0};
    for (final g in games) {
      final f = g.finishedAt;
      if (g.status.isStar && f != null && perMonth.containsKey(key(f))) {
        perMonth[key(f)] = perMonth[key(f)]! + 1;
      }
    }

    // Most first; "Sin plataforma" always last, it isn't one.
    final platformBars = platforms.entries.toList()
      ..sort((a, b) {
        final none =
            (a.key == noPlatform ? 1 : 0) - (b.key == noPlatform ? 1 : 0);
        if (none != 0) return none;
        return b.value != a.value
            ? b.value.compareTo(a.value)
            : a.key.compareTo(b.key);
      });

    final bySource = <SeronSource, int>{};
    for (final e in ledger) {
      bySource[e.source] = (bySource[e.source] ?? 0) + e.amount;
    }
    final sources = [for (final e in bySource.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));

    return Insights(
      worlds: games.length,
      stars: stars,
      hours: hours,
      finishRate: started == 0 ? 0 : stars / started,
      hoursByGenre: genres,
      starsByMonth: [
        for (final m in months) Bar(key(m), perMonth[key(m)]!.toDouble()),
      ],
      platforms: [for (final e in platformBars) Bar(e.key, e.value.toDouble())],
      statuses: statuses,
      averageRating: ratings.isEmpty
          ? null
          : ratings.reduce((a, b) => a + b) / ratings.length,
      longest: longest,
      favorite: favorite,
      seronBySource: sources,
    );
  }
}
