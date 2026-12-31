import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sky/sky_map.dart';
import 'baked_paint.dart';
import 'glow_batch.dart';
import 'sky_camera.dart';
import 'sky_labels.dart';
import 'sky_clock.dart';
import 'sky_palette.dart';
import '../../../l10n/l10n.dart';

/// Each constellation's own light, fixed by its place in the sky.
Color constellationHue(String genre) {
  const hues = [
    AppColors.seron,
    AppColors.astral,
    AppColors.terminado,
    Color(0xFFB57CFF),
    Color(0xFF4FD1E8),
    Color(0xFFFF9AC8),
    Color(0xFF9FB4E8),
  ];
  final slot =
      SkyMap.slotOf(genre) ??
      genre.codeUnits.fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff);
  return hues[slot % hues.length];
}

/// The still part of the sky of Asobi: the lines of each constellation and
/// the dark worlds. Painted once per library change.
class ConstellationPainter extends CustomPainter {
  ConstellationPainter(
    this.map, {
    this.tsuki = false,
    this.lineWidth = 1.4,
    this.focus,
  }) : super(repaint: focus?.moving);

  final SkyMap map;
  final SkyFocus? focus;

  /// A plain Tsuki in the middle, for thumbnails (the real one is a widget).
  final bool tsuki;
  final double lineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (tsuki) {
      canvas.drawCircle(
        SkyMap.center,
        260,
        Paint()
          ..shader = ui.Gradient.radial(SkyMap.center, 260, [
            AppColors.seron.withValues(alpha: 0.35),
            AppColors.seron.withValues(alpha: 0),
          ]),
      );
      canvas.drawCircle(
        SkyMap.center,
        90,
        Paint()..color = AppColors.luna.withValues(alpha: 0.9),
      );
    }
    for (final c in map.constellations) {
      final hue = constellationHue(c.genre);
      final light = focus?.lightOf(c.genre) ?? 1;
      final glow = Paint()
        ..color = hue.withValues(alpha: 0.18 * light)
        ..strokeWidth = lineWidth * 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      final line = Paint()
        ..color = hue.withValues(alpha: 0.45 * light)
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round;
      for (final (a, b) in c.lines) {
        final pa = c.stars[a].position, pb = c.stars[b].position;
        canvas.drawLine(pa, pb, glow);
        canvas.drawLine(pa, pb, line);
      }
      // Dark worlds: a faint ring where a star could burn again.
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.estrellaApagada.withValues(alpha: 0.7 * light);
      for (final s in c.stars) {
        if (!s.isLit) canvas.drawCircle(s.position, s.radius + 1.5, ring);
      }
    }
  }

  @override
  bool shouldRepaint(ConstellationPainter old) =>
      old.map != map || old.lineWidth != lineWidth || old.focus != focus;
}

/// A star's light, worked out once per map: this is drawn on every frame.
class _Light {
  _Light(this.star)
    : halo = rgbOf(_hueOf(star)),
      core = star.isLit
          ? Color.lerp(_hueOf(star), Colors.white, 0.55)!
          : AppColors.estrellaApagada.withValues(alpha: 0.8),
      phase = (star.game.id.hashCode % 628) / 100,
      radius = star.radius,
      lit = star.isLit,
      whole = star.isWhole;

  final SkyStar star;
  final int halo;
  final Color core;
  final double phase, radius;
  final bool lit, whole;

  static Color _hueOf(SkyStar s) =>
      s.isWhole ? AppColors.completo : constellationHue(s.constellation);

  static final _of = Expando<List<_Light>>();
  static List<_Light> of(SkyMap map) =>
      _of[map] ??= [for (final s in map.stars) _Light(s)];
}

/// The living part: every lit star breathing, and the whole ones sparkling.
class StarsPainter extends CustomPainter {
  StarsPainter(
    this.map,
    this.clock,
    this.palette, {
    required this.zoom,
    this.window,
    this.focus,
  }) : super(repaint: Listenable.merge([clock, focus?.moving]));

  final SkyMap map;
  final SkyClock? clock;
  final SkyPalette palette;

  /// The current zoom: however far out, a star never shrinks below a few
  /// pixels on screen.
  final double Function() zoom;

  /// What's on screen: the rest isn't drawn.
  final Rect Function()? window;
  final SkyFocus? focus;

  /// One batch of halos per sky: stamped in a single call instead of a
  /// blurred circle per star per frame.
  static final _halos = Expando<GlowBatch>();

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.t ?? 0;
    final z = zoom();
    final minRadius = 2.4 / z;
    final blur = 7 / z.clamp(0.2, 1.0);
    final lights = _Light.of(map);
    final halos = _halos[map] ??= GlowBatch(lights.length);
    final seen = window?.call().inflate(60 + 20 / z);
    final core = Paint();
    final ray = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.3 / z.clamp(0.2, 1.0);
    double beat(_Light s) => 0.5 + 0.5 * math.sin(t * 1.3 + s.phase);
    double sizeOf(_Light s) => math.max(s.radius, minRadius * (s.radius / 2.6));
    // Halos first, all in one call; then the cores and sparkles over them.
    for (var i = 0; i < lights.length; i++) {
      final s = lights[i], at = s.star.position;
      if (!s.lit || (seen != null && !seen.contains(at))) {
        halos.set(i, 0, 0, 0, 0, 0);
        continue;
      }
      halos.set(
        i,
        at.dx,
        at.dy,
        sizeOf(s) * 3.2 + blur * 2,
        s.halo,
        (0.30 + 0.25 * beat(s)) * (focus?.lightOf(s.star.constellation) ?? 1),
      );
    }
    halos.draw(canvas);

    for (final s in lights) {
      final at = s.star.position;
      if (seen != null && !seen.contains(at)) continue;
      final light = focus?.lightOf(s.star.constellation) ?? 1;
      core.color = light == 1
          ? s.core
          : s.core.withValues(alpha: s.core.a * light);
      if (!s.lit) {
        canvas.drawCircle(at, math.max(s.radius, minRadius) * 0.6, core);
        continue;
      }
      final tw = beat(s);
      final r = sizeOf(s);
      canvas.drawCircle(at, r * (0.9 + 0.12 * tw), core);
      if (s.whole) {
        // A four-pointed sparkle: the world shines whole.
        final len = r * (_rays + _raysMore * tw);
        ray.color = AppColors.completo.withValues(
          alpha: (0.55 + 0.35 * tw) * light,
        );
        canvas
          ..drawLine(at - Offset(len, 0), at + Offset(len, 0), ray)
          ..drawLine(at - Offset(0, len), at + Offset(0, len), ray);
      }
    }
  }

  /// How long a whole star's rays are, in radii, and how much more as it
  /// twinkles.
  static const _rays = 3.2, _raysMore = 1.2;

  /// How far up [s] reaches at [zoom], rays and all.
  static double reachOf(SkyStar s, double zoom) =>
      math.max(s.radius, 2.4 / zoom * (s.radius / 2.6)) *
      (s.isWhole ? _rays + _raysMore : 1);

  @override
  bool shouldRepaint(StarsPainter old) =>
      old.map != map ||
      old.palette != palette ||
      old.clock != clock ||
      old.focus != focus;
}

/// Where a constellation's name goes: over its stars or [below] them, how far
/// [aside] of their middle (in its own widths), and [away] from them (in its
/// own heights) past where it'd be.
typedef _Side = ({bool below, double aside, double away});

/// The names: each constellation's above it, and each world's under its
/// star once close enough. Always the same size on screen, whatever the zoom.
class NamesPainter extends CustomPainter {
  NamesPainter(
    this.map,
    this.sight,
    this.l, {
    required this.whole,
    this.chosen,
  });

  final SkyMap map;
  final SkySight sight;

  /// The genre looked at, if any: the other names go dim.
  final String? chosen;
  double get scale => sight.scale;

  /// The scale the whole sky is seen at: when names are nearest to each
  /// other.
  final double whole;

  double _light(String genre) => chosen == null || chosen == genre ? 1 : 0.3;

  /// Painters have no context: the words come in ready.
  final AppLocalizations l;

  // The app's own letters, asked for once.
  static final _genre = AppFonts.ui(
    size: 11,
    weight: FontWeight.w700,
    letterSpacing: 2.5,
  );
  static final _word = AppFonts.ui(size: 11.5);

  /// A constellation's name and how many it has, laid out.
  TextPainter _nameOf(Constellation c) {
    final light = _light(c.genre);
    return SkyLabels.of(
      TextSpan(
        children: [
          TextSpan(
            text: l.genre(c.genre).toUpperCase(),
            style: _genre.copyWith(
              color: constellationHue(c.genre).withValues(alpha: 0.9 * light),
            ),
          ),
          TextSpan(
            text: '\n${_count(c)}',
            style: _word.copyWith(
              fontSize: 9.5,
              color: AppColors.lunaFaint.withValues(
                alpha: AppColors.lunaFaint.a * light,
              ),
            ),
          ),
        ],
      ),
      maxWidth: 220,
    );
  }

  /// Where [c]'s name goes with the sky at [scale], [name] being its size on
  /// screen: over its highest star (clear too of the rays of the whole ones
  /// under the words), or under its lowest.
  static Rect _placeOf(Constellation c, Size name, double scale, _Side side) {
    final (:below, :aside, :away) = side;
    final px = 1 / scale;
    final x = c.anchor.dx + aside * name.width * px;
    final wide = (name.width / 2 + 4) * px;
    final way = below ? -1.0 : 1.0; // up, or down
    var edge = 0.0;
    for (final s in c.stars) {
      final under = (s.position.dx - x).abs() < wide;
      final far = under && s.isLit
          ? StarsPainter.reachOf(s, scale) - 8 * px
          : 0.0;
      final out = (c.anchor.dy - s.position.dy) * way;
      edge = math.max(edge, out + math.max(s.radius, far));
    }
    final near = c.anchor.dy - (edge + (14 + away * name.height) * px) * way;
    return Rect.fromLTWH(
      x - name.width * px / 2,
      below ? near : near - name.height * px,
      name.width * px,
      name.height * px,
    );
  }

  /// Which side of its stars each name goes, for [map] in [l]'s words: over
  /// them, unless others' stars or names are there and there's more room
  /// under them or a little to one side. Chosen once, as the whole sky is
  /// seen: a name never changes sides as the sky comes nearer.
  static Map<String, _Side> _sidesOf(NamesPainter of) {
    if (_sided case (final map, final words, final whole, final sides)
        when identical(map, of.map) &&
            words == of.l.localeName &&
            whole == of.whole) {
      return sides;
    }
    final sides = <String, _Side>{};
    final places = <Constellation, Rect>{};
    // Each takes its best place with the others where they are; twice more,
    // for those that came first to make room for the last.
    for (var round = 0; round < 3; round++) {
      for (final c in of.map.constellations) {
        final name = of._nameOf(c).size;
        var least = double.infinity;
        for (final side in _choices) {
          final at = _placeOf(c, name, of.whole, side);
          // Where it's expected weighs, and a star behind it, and another
          // name most of all.
          var cost =
              (side.below ? 0.4 : 0.0) +
              side.aside.abs() * 1.5 +
              side.away * 0.6;
          final near = at.inflate(3 / of.whole);
          // Tsuki, in the middle.
          if (near.overlaps(_moon)) cost += 2;
          var own = double.infinity, others = double.infinity;
          for (final o in of.map.constellations) {
            for (final s in o.stars) {
              final reach = Rect.fromCircle(
                center: s.position,
                radius: s.radius,
              );
              if (near.overlaps(reach)) cost += o == c ? 1 : 2;
              final d = (s.position - at.center).distance;
              if (o == c) {
                own = math.min(own, d);
              } else {
                others = math.min(others, d);
              }
            }
            if (o == c) continue;
            if (places[o] case final taken? when near.overlaps(taken)) {
              cost += 4;
            }
          }
          // Nearer to others' stars, it'd be taken for theirs.
          if (others < own) cost += 3;
          if (cost < least) {
            least = cost;
            places[c] = at;
            sides[c.genre] = side;
          }
        }
      }
    }
    _sided = (of.map, of.l.localeName, of.whole, sides);
    return sides;
  }

  static final _choices = [
    for (final below in [false, true])
      for (final aside in [0.0, -0.3, 0.3, -0.6, 0.6])
        for (final away in [0.0, 0.5, 1.0])
          (below: below, aside: aside, away: away),
  ];

  /// The last sky's, kept while it's the same.
  static (SkyMap, String, double, Map<String, _Side>)? _sided;

  static final _moon = Rect.fromCircle(center: SkyMap.center, radius: 100);

  /// The constellation whose name is at [point] with the sky at [scale], or
  /// [slop] screen pixels from it.
  static Constellation? namedAt(
    SkyMap map,
    AppLocalizations l,
    Offset point, {
    required double scale,
    required double whole,
    double slop = 8,
  }) {
    final p = NamesPainter(
      map,
      (scale: scale, area: Rect.largest),
      l,
      whole: whole,
    );
    final sides = _sidesOf(p);
    for (final c in map.constellations) {
      final side = sides[c.genre]!;
      final at = _placeOf(c, p._nameOf(c).size, scale, side);
      if (at.inflate(slop / scale).contains(point)) return c;
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final px = 1 / scale; // one screen pixel, in sky units
    final sides = _sidesOf(this);
    for (final c in map.constellations) {
      final tp = _nameOf(c);
      final side = sides[c.genre]!;
      final at = _placeOf(c, tp.size, scale, side);
      SkyLabels.paint(canvas, tp, at.topLeft, px);
    }

    final opacity = ((scale - SkyCamera.titlesFrom) / 0.4).clamp(0.0, 1.0);
    if (opacity == 0) return;
    for (final s in map.stars) {
      if (!sight.area.contains(s.position)) continue;
      final tp = SkyLabels.of(
        TextSpan(
          text: s.game.title,
          style: _word.copyWith(
            fontSize: 11.5,
            color: (s.isLit ? AppColors.luna : AppColors.lunaFaint).withValues(
              alpha: opacity * _light(s.constellation) * (s.isLit ? 0.75 : 0.5),
            ),
          ),
        ),
        maxWidth: 140,
        maxLines: 1,
      );
      SkyLabels.paint(
        canvas,
        tp,
        s.position +
            Offset(-tp.width * px / 2, math.max(s.radius, 2.4 * px) + 8 * px),
        px,
      );
    }
  }

  String _count(Constellation c) {
    final dark = c.stars.length - c.lit;
    return [
      if (c.lit > 0) l.starsCount(c.lit),
      if (dark > 0) l.darkCount(dark),
    ].join(' · ');
  }

  @override
  bool shouldRepaint(NamesPainter old) =>
      old.map != map ||
      old.sight != sight ||
      old.whole != whole ||
      old.chosen != chosen ||
      old.l != l;
}

/// The whole sky, small and still: for a card.
class SkyThumbnail extends StatelessWidget {
  const SkyThumbnail({super.key, required this.map, this.baked = true});
  final SkyMap map;

  /// Kept as a picture of the screen's sharpness. Off for what's shared,
  /// drawn larger than the screen shows it.
  final bool baked;

  /// Drawn once into a picture: hundreds of stars and glowing lines that
  /// don't move, under a sky that does.
  @override
  Widget build(BuildContext context) {
    final painter = _ThumbnailPainter(
      map,
      SkyPalette.of(SkyThemeScope.of(context)),
    );
    return SizedBox.expand(
      // As wide as its card: a picture has no size of its own, and one left
      // to choose took none, and drew nothing.
      child: baked
          ? BakedPaint(painter: painter, maxScale: 3)
          : CustomPaint(painter: painter),
    );
  }
}

/// The whole sky, fitted into the box.
class _ThumbnailPainter extends CustomPainter {
  _ThumbnailPainter(this.map, this.palette);

  final SkyMap map;
  final SkyPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final b = map.bounds.inflate(40);
    final scale = math.min(size.width / b.width, size.height / b.height);
    final dx = (size.width - b.width * scale) / 2 - b.left * scale;
    final dy = (size.height - b.height * scale) / 2 - b.top * scale;
    const sky = Size.square(SkyMap.size);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(dx, dy)
      ..scale(scale);
    ConstellationPainter(
      map,
      tsuki: true,
      lineWidth: 1.4 / scale.clamp(0.05, 1),
    ).paint(canvas, sky);
    StarsPainter(
      map,
      null,
      palette,
      zoom: () => scale * 1.4,
    ).paint(canvas, sky);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbnailPainter old) =>
      old.map != map || old.palette != palette;
}
