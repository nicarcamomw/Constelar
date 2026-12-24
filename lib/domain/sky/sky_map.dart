import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../catalog/catalog.dart';
import '../entities/game.dart';
import '../logic/library_query.dart' show normalize;

/// One world in the sky: a star if it was finished, a dark world if it was
/// left behind.
class SkyStar {
  const SkyStar({
    required this.game,
    required this.position,
    required this.constellation,
  });

  final Game game;

  /// In sky units; Tsuki sits at [SkyMap.center].
  final Offset position;
  final String constellation;

  bool get isLit => game.status.isStar;
  bool get isWhole => game.status == GameStatus.completo;

  /// Brighter the more hours went into it. Sky units.
  double get radius => isLit
      ? 2.6 +
            math.min(4.4, math.log(1 + game.hours) * 0.9) +
            (isWhole ? 1.2 : 0)
      : 2.2;
}

/// A genre, drawn: its stars and the lines that join them.
class Constellation {
  const Constellation({
    required this.genre,
    required this.anchor,
    required this.stars,
    required this.lines,
  });

  final String genre;

  /// Where the constellation lives; stars gather around it.
  final Offset anchor;
  final List<SkyStar> stars;

  /// Pairs of indexes into [stars]: the lines between lit stars.
  final List<(int, int)> lines;

  int get lit => stars.where((s) => s.isLit).length;

  /// The part of the sky its stars take up.
  Rect get bounds {
    var r = Rect.fromCircle(center: anchor, radius: 40);
    for (final s in stars) {
      r = r.expandToInclude(Rect.fromCircle(center: s.position, radius: 40));
    }
    return r;
  }
}

/// The sky of Asobi, laid out. Pure geometry: the same library always draws
/// the same sky, and a new star never moves the old ones.
class SkyMap {
  SkyMap._(this.constellations);

  /// The sky is a square of [size] units with Tsuki in the middle.
  static const double size = 3000;
  static const center = Offset(size / 2, size / 2);

  /// Where worlds without a genre wander.
  static const errantes = 'Errantes';

  /// Genres that describe how a world was made rather than what it is: a
  /// world only lands in one of these if it has nothing else.
  static const _secondary = {'indie', 'multijugador'};

  final List<Constellation> constellations;

  Iterable<SkyStar> get stars => constellations.expand((c) => c.stars);
  int get lit => stars.where((s) => s.isLit).length;
  bool get isDark => lit == 0;

  /// Finished and 100 % worlds are stars; abandoned ones stay as dark worlds
  /// that can be lit again. Playing and pending worlds aren't in the sky yet.
  factory SkyMap.of(Iterable<Game> games) {
    final byGenre = <String, List<Game>>{};
    for (final g in games) {
      if (!g.status.isStar && g.status != GameStatus.abandonado) continue;
      byGenre.putIfAbsent(primaryGenre(g), () => []).add(g);
    }
    final unknown = byGenre.keys.where((k) => slotOf(k) == null).toList()
      ..sort();
    return SkyMap._(
      [
        for (final entry in byGenre.entries)
          _constellation(
            entry.key,
            slotOf(entry.key) ??
                Catalog.genres.length + 1 + unknown.indexOf(entry.key),
            entry.value,
          ),
      ]..sort((a, b) => a.genre.compareTo(b.genre)),
    );
  }

  /// The constellation a world belongs to: its first genre that says what it
  /// is, in the catalog's spelling.
  static String primaryGenre(Game g) {
    if (g.genres.isEmpty) return errantes;
    final main = g.genres.firstWhere(
      (x) => !_secondary.contains(normalize(x)),
      orElse: () => g.genres.first,
    );
    final slot = _slots[normalize(main)];
    return slot == null ? main.trim() : Catalog.genres[slot];
  }

  /// A fixed place per catalog genre, so constellations never wander.
  static int? slotOf(String genre) =>
      genre == errantes ? Catalog.genres.length : _slots[normalize(genre)];

  /// The catalog's genres by their plain spelling, read once.
  static final _slots = {
    for (final (i, c) in Catalog.genres.indexed.toList().reversed)
      normalize(c): i,
  };

  /// Slots spiral out from Tsuki like seeds in a sunflower: evenly spread,
  /// never crowding.
  static Offset anchorOf(int slot) {
    const golden = 2.399963229728653; // radians
    final r = 280 + 175 * math.sqrt(slot + 0.6);
    final a = slot * golden - math.pi / 2;
    return center + Offset(math.cos(a), math.sin(a)) * r;
  }

  static Constellation _constellation(
    String genre,
    int slot,
    List<Game> games,
  ) {
    final anchor = anchorOf(slot);
    // Oldest first: a new world takes the next place and the rest stay put.
    final ordered = [...games]
      ..sort((a, b) {
        final c = a.addedAt.compareTo(b.addedAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    // Each constellation turns its own way, so they don't all look alike.
    final twist = (slot * 0.9) % (2 * math.pi);
    final stars = [
      for (final (k, g) in ordered.indexed)
        SkyStar(
          game: g,
          constellation: genre,
          position: k == 0
              ? anchor
              : anchor +
                    Offset(
                          math.cos(twist + k * 2.399963229728653),
                          math.sin(twist + k * 2.399963229728653),
                        ) *
                        (46.0 * math.sqrt(k)),
        ),
    ];
    return Constellation(
      genre: genre,
      anchor: anchor,
      stars: stars,
      lines: _spanningLines(stars),
    );
  }

  /// The shortest set of lines that joins every lit star: what makes a
  /// handful of dots read as a figure.
  static List<(int, int)> _spanningLines(List<SkyStar> stars) {
    final lit = [
      for (final (i, s) in stars.indexed)
        if (s.isLit) i,
    ];
    if (lit.length < 2) return const [];
    // For each star still loose, the nearest one already joined: joining one
    // only asks the loose ones about it. Asking every pair again each time
    // took seconds with a library of thousands. On a tie, the one joined
    // first.
    final loose = lit.sublist(1);
    final near = List.filled(stars.length, 0);
    final gap = List.filled(stars.length, double.infinity);
    final joined = List.filled(stars.length, 0);
    final lines = <(int, int)>[];
    var last = lit.first;
    while (loose.isNotEmpty) {
      var best = 0;
      for (final (k, b) in loose.indexed) {
        final d = (stars[last].position - stars[b].position).distanceSquared;
        if (d < gap[b]) {
          gap[b] = d;
          near[b] = last;
        }
        final to = loose[best];
        if (gap[b] < gap[to] ||
            (gap[b] == gap[to] && joined[near[b]] < joined[near[to]])) {
          best = k;
        }
      }
      last = loose.removeAt(best);
      lines.add((near[last], last));
      joined[last] = lines.length;
    }
    return lines;
  }

  /// The constellation [point] falls in, its name over it included: that one
  /// reaches [above] its stars.
  Constellation? constellationAt(Offset point, {double above = 0}) {
    Constellation? best;
    var bestD = double.infinity;
    for (final c in constellations) {
      final b = c.bounds;
      final whole = Rect.fromLTRB(b.left, b.top - above, b.right, b.bottom);
      if (!whole.contains(point)) continue;
      final d = (whole.center - point).distanceSquared;
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    }
    return best;
  }

  /// The world nearest to [point], if one is within [reach] sky units.
  SkyStar? starAt(Offset point, {double reach = 28}) {
    SkyStar? best;
    var bestD = reach * reach;
    for (final s in stars) {
      final d = (s.position - point).distanceSquared;
      if (d <= bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }

  /// The part of the sky that has something in it, Tsuki included.
  Rect get bounds {
    var r = Rect.fromCircle(center: center, radius: 220);
    for (final s in stars) {
      r = r.expandToInclude(Rect.fromCircle(center: s.position, radius: 60));
    }
    return r;
  }
}
