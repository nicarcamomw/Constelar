import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/sun_map.dart';
import '../../../l10n/l10n.dart';
import '../../screens/sunny/movies/movie_visuals.dart' show movieGenreName;
import 'glow_batch.dart';
import 'sky_clock.dart';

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

/// The still part of Sunny's sky: each orbit's ring and the ashes. Painted
/// once per cinema change.
class OrbitsPainter extends CustomPainter {
  OrbitsPainter(this.map, {this.lineWidth = 1.2});

  final SunMap map;
  final double lineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final ash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF9C8A86).withValues(alpha: 0.7);
    for (final o in map.orbits) {
      final hue = orbitHue(o.genre);
      canvas
        ..drawCircle(
          SunMap.center,
          o.radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = lineWidth * 5
            ..color = hue.withValues(alpha: 0.035),
        )
        ..drawCircle(
          SunMap.center,
          o.radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = lineWidth
            ..color = hue.withValues(alpha: 0.2),
        );
      for (final e in o.embers) {
        if (!e.isLit) canvas.drawCircle(e.position, e.radius + 1.5, ash);
      }
    }
  }

  @override
  bool shouldRepaint(OrbitsPainter old) =>
      old.map != map || old.lineWidth != lineWidth;
}

/// The living part: every ember breathing, the loved ones flaring.
class EmbersPainter extends CustomPainter {
  EmbersPainter(this.map, this.clock, {required this.zoom})
    : super(repaint: clock);

  final SunMap map;
  final SkyClock? clock;

  /// The current zoom: however far out, an ember never shrinks below a few
  /// pixels on screen.
  final double Function() zoom;

  static final _halos = Expando<GlowBatch>();
  static final _lists = Expando<List<SunEmber>>();

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.t ?? 0;
    final z = zoom();
    final minRadius = 2.4 / z;
    final blur = 7 / z.clamp(0.2, 1.0);
    final embers = _lists[map] ??= map.embers.toList(growable: false);
    final halos = _halos[map] ??= GlowBatch(embers.length);
    final core = Paint();
    final ray = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.3 / z.clamp(0.2, 1.0);
    for (var i = 0; i < embers.length; i++) {
      final e = embers[i];
      if (!e.isLit) {
        halos.set(i, 0, 0, 0, 0, 0);
        continue;
      }
      final tw = 0.5 + 0.5 * math.sin(t * 1.1 + _phase(e));
      final r = math.max(e.radius, minRadius * (e.radius / 2.6));
      halos.set(
        i,
        e.position.dx,
        e.position.dy,
        r * 3.4 + blur * 2,
        rgbOf(orbitHue(e.genre)),
        0.32 + 0.26 * tw,
      );
    }
    halos.draw(canvas);
    for (final e in embers) {
      if (!e.isLit) {
        canvas.drawCircle(
          e.position,
          math.max(e.radius * 0.6, minRadius * 0.6),
          core..color = const Color(0xFF9C8A86).withValues(alpha: 0.8),
        );
        continue;
      }
      final tw = 0.5 + 0.5 * math.sin(t * 1.1 + _phase(e));
      final r = math.max(e.radius, minRadius * (e.radius / 2.6));
      core.color = Color.lerp(orbitHue(e.genre), SunnyColors.corazon, 0.55)!;
      canvas.drawCircle(e.position, r * (0.9 + 0.12 * tw), core);
      if (e.isLoved) {
        // Loved: a small flare, four rays.
        final len = r * (3 + 1.2 * tw);
        ray.color = SunnyColors.corazon.withValues(alpha: 0.5 + 0.35 * tw);
        canvas
          ..drawLine(
            e.position - Offset(len, 0),
            e.position + Offset(len, 0),
            ray,
          )
          ..drawLine(
            e.position - Offset(0, len),
            e.position + Offset(0, len),
            ray,
          );
      }
    }
  }

  static double _phase(SunEmber e) => (e.movie.id.hashCode % 628) / 100;

  @override
  bool shouldRepaint(EmbersPainter old) => old.map != map || old.clock != clock;
}

/// The names: each orbit's on top of its ring, and each title under its
/// ember once close enough. The same size on screen, whatever the zoom.
class OrbitNamesPainter extends CustomPainter {
  OrbitNamesPainter(this.map, this.scale, this.l);

  final SunMap map;
  final double scale;
  final AppLocalizations l;

  @override
  void paint(Canvas canvas, Size size) {
    final px = 1 / scale;
    // Nearest first (the most watched): one that would cover another's
    // waits until the sky is close enough for both.
    final taken = <Rect>[];
    for (final o in map.orbits) {
      final hue = orbitHue(o.genre);
      final dark = o.embers.length - o.lit;
      final tp = TextPainter(
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        text: TextSpan(
          children: [
            TextSpan(
              text: orbitName(l, o.genre).toUpperCase(),
              style: AppFonts.ui(
                size: 11 * px,
                letterSpacing: 2.5 * px,
                weight: FontWeight.w700,
                color: hue.withValues(alpha: 0.95),
              ),
            ),
            TextSpan(
              text:
                  '\n${[if (o.lit > 0) l.sunEmbers(o.lit), if (dark > 0) l.sunAshes(dark)].join(' · ')}',
              style: AppFonts.ui(size: 9.5 * px, color: AppColors.lunaFaint),
            ),
          ],
        ),
      )..layout(maxWidth: 240 * px);
      // On its ring, where there's most room between its titles, on a
      // dark pad so the ring doesn't cross it.
      final mid =
          SunMap.center +
          Offset(math.cos(o.labelAngle), math.sin(o.labelAngle)) * o.radius;
      final at = mid - Offset(tp.width / 2, tp.height / 2);
      final pad = (at & tp.size).inflate(6 * px);
      if (taken.any((r) => r.overlaps(pad.inflate(4 * px)))) continue;
      taken.add(pad);
      canvas.drawRRect(
        RRect.fromRectAndRadius(pad, Radius.circular(8 * px)),
        Paint()..color = SunnyColors.ocaso.withValues(alpha: 0.85),
      );
      tp.paint(canvas, at);
    }

    final opacity = ((scale - 0.7) / 0.4).clamp(0.0, 1.0);
    if (opacity == 0) return;
    for (final e in map.embers) {
      final tp = TextPainter(
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
        text: TextSpan(
          text: e.movie.title,
          style: AppFonts.ui(
            size: 11.5 * px,
            color: (e.isLit ? AppColors.luna : AppColors.lunaFaint).withValues(
              alpha: opacity * (e.isLit ? 0.75 : 0.5),
            ),
          ),
        ),
      )..layout(maxWidth: 140 * px);
      tp.paint(
        canvas,
        e.position +
            Offset(-tp.width / 2, math.max(e.radius, 2.4 * px) + 8 * px),
      );
    }
  }

  @override
  bool shouldRepaint(OrbitNamesPainter old) =>
      old.map != map || old.scale != scale || old.l != l;
}

/// The whole of Sunny's sky, small and still: for a card.
class SunSkyThumbnail extends StatelessWidget {
  const SunSkyThumbnail({super.key, required this.map});
  final SunMap map;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size.infinite, painter: _ThumbPainter(map)),
  );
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
    OrbitsPainter(
      map,
      lineWidth: 1.2 / scale.clamp(0.05, 1),
    ).paint(canvas, sky);
    EmbersPainter(map, null, zoom: () => scale * 1.4).paint(canvas, sky);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.map != map;
}
