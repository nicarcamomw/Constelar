import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/sky/sky_map.dart';
import 'glow_batch.dart';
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
  ConstellationPainter(this.map, {this.tsuki = false, this.lineWidth = 1.4});

  final SkyMap map;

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
      final glow = Paint()
        ..color = hue.withValues(alpha: 0.18)
        ..strokeWidth = lineWidth * 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      final line = Paint()
        ..color = hue.withValues(alpha: 0.45)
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
        ..color = AppColors.abandonado.withValues(alpha: 0.7);
      for (final s in c.stars) {
        if (!s.isLit) canvas.drawCircle(s.position, s.radius + 1.5, ring);
      }
    }
  }

  @override
  bool shouldRepaint(ConstellationPainter old) =>
      old.map != map || old.lineWidth != lineWidth;
}

/// The living part: every lit star breathing, and the whole ones sparkling.
class StarsPainter extends CustomPainter {
  StarsPainter(this.map, this.clock, this.palette, {required this.zoom})
    : super(repaint: clock);

  final SkyMap map;
  final SkyClock? clock;
  final SkyPalette palette;

  /// The current zoom: however far out, a star never shrinks below a few
  /// pixels on screen.
  final double Function() zoom;

  /// One batch of halos per sky: stamped in a single call instead of a
  /// blurred circle per star per frame.
  static final _halos = Expando<GlowBatch>();

  /// The stars as a list, made once per sky (the map gives them lazily).
  static final _lists = Expando<List<SkyStar>>();

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.t ?? 0;
    final minRadius = 2.4 / zoom();
    final blur = 7 / zoom().clamp(0.2, 1.0);
    final stars = _lists[map] ??= map.stars.toList(growable: false);
    final halos = _halos[map] ??= GlowBatch(stars.length);
    final core = Paint();
    final ray = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.3 / zoom().clamp(0.2, 1.0);
    // Halos first, all in one call; then the cores and sparkles over them.
    for (var i = 0; i < stars.length; i++) {
      final s = stars[i];
      if (!s.isLit) {
        halos.set(i, 0, 0, 0, 0, 0);
        continue;
      }
      final tw = 0.5 + 0.5 * math.sin(t * 1.3 + _phase(s));
      final r = math.max(s.radius, minRadius * (s.radius / 2.6));
      halos.set(
        i,
        s.position.dx,
        s.position.dy,
        r * 3.2 + blur * 2,
        rgbOf(_hueOf(s)),
        0.30 + 0.25 * tw,
      );
    }
    halos.draw(canvas);

    for (final s in stars) {
      if (!s.isLit) {
        canvas.drawCircle(
          s.position,
          math.max(s.radius * 0.6, minRadius * 0.6),
          core..color = AppColors.abandonado.withValues(alpha: 0.8),
        );
        continue;
      }
      final tw = 0.5 + 0.5 * math.sin(t * 1.3 + _phase(s));
      final hue = _hueOf(s);
      final r = math.max(s.radius, minRadius * (s.radius / 2.6));
      core.color = Color.lerp(hue, Colors.white, 0.55)!;
      canvas.drawCircle(s.position, r * (0.9 + 0.12 * tw), core);
      if (s.isWhole) {
        // A four-pointed sparkle: the world shines whole.
        final len = r * (3.2 + 1.2 * tw);
        ray.color = AppColors.completo.withValues(alpha: 0.55 + 0.35 * tw);
        canvas.drawLine(
          s.position - Offset(len, 0),
          s.position + Offset(len, 0),
          ray,
        );
        canvas.drawLine(
          s.position - Offset(0, len),
          s.position + Offset(0, len),
          ray,
        );
      }
    }
  }

  static double _phase(SkyStar s) => (s.game.id.hashCode % 628) / 100;

  static Color _hueOf(SkyStar s) =>
      s.isWhole ? AppColors.completo : constellationHue(s.constellation);

  @override
  bool shouldRepaint(StarsPainter old) =>
      old.map != map || old.palette != palette || old.clock != clock;
}

/// The names: each constellation's above it, and each world's under its
/// star once close enough. Always the same size on screen, whatever the zoom.
class NamesPainter extends CustomPainter {
  NamesPainter(this.map, this.scale, this.l);

  final SkyMap map;
  final double scale;

  /// Painters have no context: the words come in ready.
  final AppLocalizations l;

  @override
  void paint(Canvas canvas, Size size) {
    final px = 1 / scale; // one screen pixel, in sky units
    for (final c in map.constellations) {
      final hue = constellationHue(c.genre);
      var top = c.anchor.dy;
      for (final s in c.stars) {
        top = math.min(top, s.position.dy - s.radius);
      }
      final tp = TextPainter(
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        text: TextSpan(
          children: [
            TextSpan(
              text: l.genre(c.genre).toUpperCase(),
              style: TextStyle(
                fontSize: 11 * px,
                letterSpacing: 2.5 * px,
                fontWeight: FontWeight.w700,
                color: hue.withValues(alpha: 0.9),
              ),
            ),
            TextSpan(
              text: '\n${_count(c)}',
              style: TextStyle(fontSize: 9.5 * px, color: AppColors.lunaFaint),
            ),
          ],
        ),
      )..layout(maxWidth: 220 * px);
      tp.paint(
        canvas,
        Offset(c.anchor.dx - tp.width / 2, top - 14 * px - tp.height),
      );
    }

    final opacity = ((scale - 0.7) / 0.4).clamp(0.0, 1.0);
    if (opacity == 0) return;
    for (final s in map.stars) {
      final tp = TextPainter(
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
        text: TextSpan(
          text: s.game.title,
          style: TextStyle(
            fontSize: 11.5 * px,
            color: (s.isLit ? AppColors.luna : AppColors.lunaFaint).withValues(
              alpha: opacity * (s.isLit ? 0.75 : 0.5),
            ),
          ),
        ),
      )..layout(maxWidth: 140 * px);
      tp.paint(
        canvas,
        s.position +
            Offset(-tp.width / 2, math.max(s.radius, 2.4 * px) + 8 * px),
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
      old.map != map || old.scale != scale || old.l != l;
}

/// The whole sky, small and still: for a card.
class SkyThumbnail extends StatelessWidget {
  const SkyThumbnail({super.key, required this.map});
  final SkyMap map;

  @override
  Widget build(BuildContext context) {
    final palette = SkyPalette.of(SkyThemeScope.of(context));
    return LayoutBuilder(
      builder: (context, box) {
        final b = map.bounds.inflate(40);
        final scale = math.min(
          box.maxWidth / b.width,
          box.maxHeight / b.height,
        );
        final dx = (box.maxWidth - b.width * scale) / 2 - b.left * scale;
        final dy = (box.maxHeight - b.height * scale) / 2 - b.top * scale;
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: 0,
            minHeight: 0,
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: Transform(
              transform: Matrix4.identity()
                ..translateByDouble(dx, dy, 0, 1)
                ..scaleByDouble(scale, scale, 1, 1),
              child: SizedBox.square(
                dimension: SkyMap.size,
                child: CustomPaint(
                  painter: ConstellationPainter(
                    map,
                    tsuki: true,
                    lineWidth: 1.4 / scale.clamp(0.05, 1),
                  ),
                  foregroundPainter: StarsPainter(
                    map,
                    null,
                    palette,
                    zoom: () => scale * 1.4,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
