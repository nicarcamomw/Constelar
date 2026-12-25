import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/sun_map.dart';
import '../../../l10n/l10n.dart';
import 'baked_paint.dart';
import 'glow_batch.dart';
import 'sky_camera.dart';
import 'sky_clock.dart';
import 'sky_labels.dart';

/// Each orbit's own light: warm, fixed by its genre.
Color orbitHue(String genre) {
  const hues = [
    SunnyColors.sol,
    SunnyColors.alba,
    SunnyColors.solDeep,
    SunnyColors.lavanda,
    Color(0xFFFFD27A),
    Color(0xFFFF9F6B),
    Color(0xFFE8A0C8),
  ];
  final i = SunMap.order.indexOf(genre);
  final slot = i >= 0
      ? i
      : genre.codeUnits.fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff);
  return hues[slot % hues.length];
}

/// An orbit's name, as the cinema calls its genre.
String orbitName(AppLocalizations l, String genre) =>
    genre == SunMap.errantes ? l.sunNoGenre : movieGenreName(l, genre);

/// The still part of Sunny's sky: each orbit's ring, a hairline whatever
/// the zoom, and the ashes, hollow on it. Repainted only as the zoom steps.
class OrbitsPainter extends CustomPainter {
  OrbitsPainter(this.map, {required this.scale, this.focus})
    : super(repaint: focus?.moving);

  final SunMap map;
  final double scale;
  final SkyFocus? focus;

  @override
  void paint(Canvas canvas, Size size) {
    final px = 1 / scale;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = px;
    final ash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1 * px;
    for (final o in map.orbits) {
      final light = focus?.lightOf(o.genre) ?? 1;
      final chosen = focus?.genre == o.genre;
      ash.color = const Color(0xFFB3A29E).withValues(alpha: 0.6 * light);
      ring.color = orbitHue(o.genre)
          .withValues(alpha: chosen ? 0.55 : (o.lit > 0 ? 0.26 : 0.14) * light);
      canvas.drawCircle(SunMap.center, o.radius, ring);
      for (final e in o.embers) {
        if (!e.isLit) {
          canvas.drawCircle(
            e.position,
            math.max(e.radius * 0.8, 2.6 * px),
            ash,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(OrbitsPainter old) =>
      old.map != map || old.scale != scale || old.focus != focus;
}

/// An ember's light, worked out once per map: this is drawn on every frame.
class _Light {
  _Light(this.ember)
    : halo = rgbOf(orbitHue(ember.genre)),
      core = Color.lerp(orbitHue(ember.genre), SunnyColors.corazon, 0.35)!,
      ring = Color.lerp(orbitHue(ember.genre), SunnyColors.corazon, 0.5)!,
      phase = (ember.movie.id.hashCode % 628) / 100,
      radius = ember.radius,
      loved = ember.isLoved;

  final SunEmber ember;
  final int halo;
  final Color core, ring;
  final double phase, radius;
  final bool loved;

  /// Only the embers: ashes don't glow.
  static final _of = Expando<List<_Light>>();
  static List<_Light> of(SunMap map) => _of[map] ??= [
    for (final e in map.embers)
      if (e.isLit) _Light(e),
  ];
}

/// The living part: every ember breathing softly; the loved ones wear a
/// fine ring of their own.
class EmbersPainter extends CustomPainter {
  EmbersPainter(
    this.map,
    this.clock, {
    required this.zoom,
    this.window,
    this.focus,
  }) : super(repaint: Listenable.merge([clock, focus?.moving]));

  final SunMap map;
  final SkyClock? clock;

  /// The current zoom: however far out, an ember never shrinks below a few
  /// pixels on screen.
  final double Function() zoom;

  /// What's on screen: the rest isn't drawn.
  final Rect Function()? window;
  final SkyFocus? focus;

  static final _halos = Expando<GlowBatch>();

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.t ?? 0;
    final px = 1 / zoom();
    final minRadius = 2.2 * px;
    final lights = _Light.of(map);
    final halos = _halos[map] ??= GlowBatch(lights.length);
    final seen = window?.call().inflate(40 + 12 * px);
    final core = Paint();
    final loved = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.min(1.2 * px, 2.4);
    double beat(_Light e) => 0.5 + 0.5 * math.sin(t * 0.9 + e.phase);
    for (var i = 0; i < lights.length; i++) {
      final e = lights[i], at = e.ember.position;
      if (seen != null && !seen.contains(at)) {
        halos.set(i, 0, 0, 0, 0, 0);
        continue;
      }
      halos.set(
        i,
        at.dx,
        at.dy,
        _radius(e, minRadius) * 2.6 + 3 * px,
        e.halo,
        (0.2 + 0.12 * beat(e)) * (focus?.lightOf(e.ember.genre) ?? 1),
      );
    }
    halos.draw(canvas);
    for (final e in lights) {
      final at = e.ember.position;
      if (seen != null && !seen.contains(at)) continue;
      final light = focus?.lightOf(e.ember.genre) ?? 1;
      final r = _radius(e, minRadius);
      core.color = light == 1 ? e.core : e.core.withValues(alpha: light);
      canvas.drawCircle(at, r, core);
      if (e.loved) {
        loved.color = e.ring.withValues(alpha: (0.5 + 0.25 * beat(e)) * light);
        canvas.drawCircle(at, r + math.max(3.2 * px, r * 0.7), loved);
      }
    }
  }

  static double _radius(_Light e, double minRadius) =>
      math.max(e.radius, minRadius * (e.radius / 2.6));

  @override
  bool shouldRepaint(EmbersPainter old) =>
      old.map != map || old.clock != clock || old.focus != focus;
}

/// The names: each orbit's curved along its ring, just outside it, and each
/// title under its ember once close enough. The same size on screen,
/// whatever the zoom.
class OrbitNamesPainter extends CustomPainter {
  OrbitNamesPainter(this.map, this.sight, this.l, {this.chosen});

  final SunMap map;
  final SkySight sight;

  /// The genre looked at, if any: its name always shows, the rest go dim.
  final String? chosen;
  double get scale => sight.scale;
  final AppLocalizations l;

  /// Letters laid out once, at their size on screen.
  static final _glyphs = <String, TextPainter>{};

  static TextPainter _glyph(String ch, TextStyle style) {
    final key =
        '$ch|${style.fontSize}|${style.color?.toARGB32()}|'
        '${style.fontWeight?.value}';
    return _glyphs[key] ??= TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(text: ch, style: style),
    )..layout();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (_glyphs.length > 600) _glyphs.clear();
    final px = 1 / scale;
    final orbits = map.orbits;
    for (final (i, o) in orbits.indexed) {
      // Room to the next ring, on screen: a name only shows once it fits.
      final room = i + 1 < orbits.length
          ? (orbits[i + 1].radius - o.radius) * scale
          : double.infinity;
      final alpha = o.genre == chosen
          ? 1.0
          : ((room - 12) / 5).clamp(0.0, 1.0) * (chosen == null ? 1 : 0.3);
      if (alpha == 0) continue;
      final hue = orbitHue(o.genre);
      final name = AppFonts.ui(
        size: 10,
        weight: FontWeight.w700,
        color: hue.withValues(alpha: 0.92 * alpha),
      );
      final count = AppFonts.ui(
        size: 9.5,
        weight: FontWeight.w500,
        color: AppColors.lunaFaint.withValues(alpha: alpha),
      );
      final letters = [
        for (final ch in orbitName(l, o.genre).toUpperCase().split(''))
          (ch, name, 2.2),
        (' ', count, 0.0),
        (' ', count, 0.0),
        for (final ch in '${o.embers.length}'.split('')) (ch, count, 0.5),
      ];
      _curve(canvas, o, letters, px, room);
    }

    final opacity = ((scale - SkyCamera.titlesFrom) / 0.4).clamp(0.0, 1.0);
    if (opacity == 0) return;
    TextStyle style(bool lit, double light) => AppFonts.ui(
      size: 11.5,
      color: (lit ? AppColors.luna : AppColors.lunaFaint).withValues(
        alpha: opacity * light * (lit ? 0.75 : 0.5),
      ),
    );
    final near = (lit: style(true, 1), ash: style(false, 1));
    final far = (lit: style(true, 0.3), ash: style(false, 0.3));
    for (final e in map.embers) {
      if (!sight.area.contains(e.position)) continue;
      final set = chosen == null || chosen == e.genre ? near : far;
      final tp = SkyLabels.of(
        TextSpan(text: e.movie.title, style: e.isLit ? set.lit : set.ash),
        maxWidth: 140,
        maxLines: 1,
      );
      SkyLabels.paint(
        canvas,
        tp,
        e.position +
            Offset(-tp.width * px / 2, math.max(e.radius, 2.4 * px) + 8 * px),
        px,
      );
    }
  }

  /// Lays [letters] along the outside of [o]'s ring, centred on its name's
  /// place, always upright: on the lower half they run the other way round.
  void _curve(
    Canvas canvas,
    SunOrbit o,
    List<(String, TextStyle, double)> letters,
    double px,
    double room,
  ) {
    final glyphs = [for (final (ch, st, _) in letters) _glyph(ch, st)];
    final widths = [
      for (final (k, g) in glyphs.indexed) g.width + letters[k].$3,
    ];
    final total = widths.fold<double>(0, (a, b) => a + b) - letters.last.$3;
    final height = glyphs.first.height;
    // On screen: just past the ring and the embers' own spread on it, or
    // halfway to the next ring when they're close.
    final band = o.radius * scale + math.min(9 + height / 2, room / 2);
    final span = total / band;
    final below = math.sin(o.labelAngle) > 0.15;
    final dir = below ? -1.0 : 1.0;
    var at = o.labelAngle - dir * span / 2;
    final radius = band * px;
    for (final (k, g) in glyphs.indexed) {
      final half = g.width / 2 / band;
      final a = at + dir * half;
      final p = SunMap.center + Offset(math.cos(a), math.sin(a)) * radius;
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(a + dir * math.pi / 2)
        ..scale(px);
      g.paint(canvas, Offset(-g.width / 2, -height / 2));
      canvas.restore();
      at += dir * widths[k] / band;
    }
  }

  @override
  bool shouldRepaint(OrbitNamesPainter old) =>
      old.map != map ||
      old.sight != sight ||
      old.chosen != chosen ||
      old.l != l;
}

/// The whole of Sunny's sky, small and still: for a card.
class SunSkyThumbnail extends StatelessWidget {
  const SunSkyThumbnail({super.key, required this.map, this.baked = true});
  final SunMap map;

  /// Kept as a picture of the screen's sharpness. Off for what's shared,
  /// drawn larger than the screen shows it.
  final bool baked;

  @override
  Widget build(BuildContext context) {
    final painter = _ThumbPainter(map);
    return SizedBox.expand(
      // One picture: hundreds of embers that don't move.
      child: baked
          ? BakedPaint(painter: painter, maxScale: 3)
          : CustomPaint(painter: painter),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.map);
  final SunMap map;

  @override
  void paint(Canvas canvas, Size size) {
    final b = map.bounds.inflate(40);
    final scale = math.min(size.width / b.width, size.height / b.height);
    final dx = (size.width - b.width * scale) / 2 - b.left * scale;
    final dy = (size.height - b.height * scale) / 2 - b.top * scale;
    const sky = Size.square(SunMap.size);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(dx, dy)
      ..scale(scale);
    // A plain sun in the middle (the real one is a widget).
    canvas
      ..drawCircle(
        SunMap.center,
        300,
        Paint()
          ..shader = RadialGradient(
            colors: [
              SunnyColors.solDeep.withValues(alpha: 0.45),
              SunnyColors.solDeep.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: SunMap.center, radius: 300)),
      )
      ..drawCircle(SunMap.center, 110, Paint()..color = SunnyColors.sol);
    OrbitsPainter(map, scale: scale / 1.3).paint(canvas, sky);
    EmbersPainter(map, null, zoom: () => scale * 1.4).paint(canvas, sky);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.map != map;
}
