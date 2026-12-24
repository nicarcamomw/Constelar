import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'movie.dart';

/// One title around Sunny's sun: an ember once seen, ash if it was left.
class SunEmber {
  const SunEmber({
    required this.movie,
    required this.position,
    required this.genre,
  });

  final Movie movie;

  /// In sky units; the sun sits at [SunMap.center].
  final Offset position;
  final String genre;

  bool get isLit => movie.status == MovieStatus.vista;

  /// Loved (rated 4.5 or more): it flares.
  bool get isLoved => isLit && (movie.rating ?? 0) >= 4.5;

  /// Bigger the more of it there was to watch: a film by its length, a
  /// series by its episodes (or seasons). Sky units.
  double get radius {
    if (!isLit) return 2.4;
    final m = movie;
    final weight = m.isSeries
        ? math.log(1 + (m.episodes ?? (m.seasons ?? 1) * 8)) * 0.95
        : math.log(1 + (m.runtime ?? 100) / 25) * 1.7;
    return 2.6 + math.min(4.6, weight) + (isLoved ? 0.8 : 0);
  }
}

/// A genre, as an orbit round the sun: its ring and the titles on it.
class SunOrbit {
  const SunOrbit({
    required this.genre,
    required this.radius,
    required this.start,
    required this.embers,
    required this.labelAngle,
  });

  final String genre;

  /// How far from the sun its ring runs, in sky units.
  final double radius;

  /// Where on the ring its first title sits (radians, 0 to the right).
  final double start;
  final List<SunEmber> embers;

  /// Where round the ring its name sits: in the widest gap between its
  /// titles and the next ring's.
  final double labelAngle;

  int get lit => embers.where((e) => e.isLit).length;
}

/// What the Controller has seen, laid out round Sunny's sun: each genre an
/// orbit, the most watched ones nearest. Pure geometry: the same cinema
/// always draws the same sky, and on its ring a new title never moves the
/// ones already there.
class SunMap {
  SunMap._(this.orbits);

  /// The sky is a square of [size] units with the sun in the middle.
  static const double size = 4000;
  static const center = Offset(size / 2, size / 2);

  /// Where titles with no genre go round.
  static const errantes = 'errantes';

  /// The genres in a fixed order: ties in how many each has go this way.
  static const order = [
    'drama',
    'comedia',
    'accion',
    'aventura',
    'cienciaFiccion',
    'animacion',
    'crimen',
    'suspenso',
    'fantasia',
    'terror',
    'misterio',
    'romance',
    'documental',
    'familia',
    'historia',
    'musica',
    'belica',
    'western',
    'telefilme',
  ];

  final List<SunOrbit> orbits;

  Iterable<SunEmber> get embers => orbits.expand((o) => o.embers);
  int get lit => embers.where((e) => e.isLit).length;
  bool get isDark => lit == 0;

  /// Seen titles are embers; dropped ones stay as ash. To see and being
  /// watched aren't in the sky yet.
  factory SunMap.of(Iterable<Movie> movies) {
    final byGenre = <String, List<Movie>>{};
    for (final m in movies) {
      if (m.status != MovieStatus.vista && m.status != MovieStatus.abandonada) {
        continue;
      }
      byGenre.putIfAbsent(primaryGenre(m), () => []).add(m);
    }
    int slot(String g) {
      final i = order.indexOf(g);
      return i < 0 ? order.length + (g == errantes ? 1 : 0) : i;
    }

    final genres = byGenre.keys.toList()
      ..sort((a, b) {
        final by = byGenre[b]!.length.compareTo(byGenre[a]!.length);
        if (by != 0) return by;
        final s = slot(a).compareTo(slot(b));
        return s != 0 ? s : a.compareTo(b);
      });
    final orbits = <SunOrbit>[];
    var radius = 330.0;
    for (final (i, g) in genres.indexed) {
      final list = byGenre[g]!;
      // A busy ring stands a little further from the last.
      radius += i == 0 ? 0 : 120 + math.min(60, list.length * 2.0);
      orbits.add(_orbit(g, radius, slot(g), list));
    }
    return SunMap._(_named(orbits));
  }

  /// The orbit a title goes round on: its first genre.
  static String primaryGenre(Movie m) =>
      m.genres.isEmpty ? errantes : m.genres.first;

  static SunOrbit _orbit(String genre, double radius, int slot, List<Movie> l) {
    // Oldest first: a new title takes the next place on its ring.
    final ordered = [...l]
      ..sort((a, b) {
        final c = a.addedAt.compareTo(b.addedAt);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    // Each ring starts its own way round, so they don't line up.
    final start = (slot * 2.399963229728653) % (2 * math.pi);
    // Each one a golden turn on from the last: spread round the whole ring
    // however many there are, and none moved when one more comes. A
    // little in and out, so a ring reads as a belt, not a wire.
    final embers = [
      for (final (k, m) in ordered.indexed)
        SunEmber(
          movie: m,
          genre: genre,
          position: _on(
            radius + const [0.0, 13.0, -13.0][k % 3],
            start + k * 2.399963229728653,
          ),
        ),
    ];
    return SunOrbit(
      genre: genre,
      radius: radius,
      start: start,
      embers: embers,
      labelAngle: _widestGap(_angles(start, embers.length)),
    );
  }

  static List<double> _angles(double start, int n) => [
    for (var k = 0; k < n; k++) (start + k * 2.399963229728653) % (2 * math.pi),
  ];

  /// Each name sits just outside its ring, between it and the next: where
  /// neither ring has a title nearby.
  static List<SunOrbit> _named(List<SunOrbit> orbits) => [
    for (final (i, o) in orbits.indexed)
      SunOrbit(
        genre: o.genre,
        radius: o.radius,
        start: o.start,
        embers: o.embers,
        labelAngle: _widestGap([
          ..._angles(o.start, o.embers.length),
          if (i + 1 < orbits.length)
            ..._angles(orbits[i + 1].start, orbits[i + 1].embers.length),
        ]),
      ),
  ];

  /// The middle of the widest stretch of a ring with none of [angles] on it.
  static double _widestGap(List<double> angles) {
    if (angles.isEmpty) return -math.pi / 2;
    final sorted = [...angles]..sort();
    var best = 0.0, at = sorted.first;
    for (var i = 0; i < sorted.length; i++) {
      final a = sorted[i];
      final b = i + 1 < sorted.length
          ? sorted[i + 1]
          : sorted.first + 2 * math.pi;
      if (b - a > best) {
        best = b - a;
        at = a + (b - a) / 2;
      }
    }
    return at;
  }

  static Offset _on(double r, double a) =>
      center + Offset(math.cos(a), math.sin(a)) * r;

  /// The title nearest to [point], if one is within [reach] sky units.
  SunEmber? emberAt(Offset point, {double reach = 28}) {
    SunEmber? best;
    var bestD = reach * reach;
    for (final e in embers) {
      final d = (e.position - point).distanceSquared;
      if (d <= bestD) {
        bestD = d;
        best = e;
      }
    }
    return best;
  }

  /// The orbit whose ring, or the name just outside it, is at [point]: the
  /// nearest one, no further than [reach].
  SunOrbit? orbitAt(Offset point, {required double reach}) {
    final d = (point - center).distance;
    SunOrbit? best;
    var bestD = reach;
    for (final o in orbits) {
      // The names sit outside: that side counts a little more.
      final off = (d - o.radius - reach / 4).abs();
      if (off <= bestD) {
        bestD = off;
        best = o;
      }
    }
    return best;
  }

  /// The part of the sky that has something in it, the sun included.
  Rect get bounds {
    var r = Rect.fromCircle(center: center, radius: 240);
    for (final o in orbits) {
      r = r.expandToInclude(Rect.fromCircle(center: center, radius: o.radius));
    }
    for (final e in embers) {
      r = r.expandToInclude(Rect.fromCircle(center: e.position, radius: 50));
    }
    return r;
  }
}
