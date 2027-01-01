import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/entities/camino.dart';
import '../../../l10n/l10n.dart';

/// A world's way as its own constellation, drawn from its [id]: the stops
/// reached lit and joined, the last one the brightest, and those ahead
/// waiting. Still, but for the light going on to the next star.
class CaminoSky extends StatefulWidget {
  const CaminoSky({
    super.key,
    required this.id,
    required this.camino,
    required this.whole,
    required this.color,
    this.height = 120,
  });

  final String id;
  final Camino camino;

  /// The world is finished: every star lit.
  final bool whole;
  final Color color;
  final double height;

  @override
  State<CaminoSky> createState() => _CaminoSkyState();
}

class _CaminoSkyState extends State<CaminoSky>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );
  late final _t = CurvedAnimation(parent: _c, curve: AppMotion.move);

  /// Where the light is (a star's index), and how many stars there are:
  /// in between while it moves.
  late ({double at, double stars}) _from = _to, _goal = _to;

  ({double at, double stars}) get _to {
    final c = widget.camino;
    final stars = widget.whole
        ? math.max(c.at, c.total ?? 0)
        // Nobody knows how many are left: a few, fading away.
        : c.total ?? math.min(c.at + 3, Camino.maxStops);
    return (
      at: (widget.whole ? stars - 1 : c.at - 1).toDouble(),
      stars: stars.toDouble(),
    );
  }

  ({double at, double stars}) get _now => (
    at: ui.lerpDouble(_from.at, _goal.at, _t.value)!,
    stars: ui.lerpDouble(_from.stars, _goal.stars, _t.value)!,
  );

  @override
  void didUpdateWidget(CaminoSky old) {
    super.didUpdateWidget(old);
    if (_to == _goal) return;
    _from = _now;
    _goal = _to;
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = widget.camino;
    return Semantics(
      label: widget.whole
          ? l.caminoWhole
          : c.total == null
          ? l.caminoStops(c.at)
          : l.caminoOf(c.at, c.total!),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _SkyPainter(
              moving: _t,
              now: () => _now,
              goal: _goal,
              seed: caminoSeed(widget.id),
              fades: c.total == null && !widget.whole,
              color: widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small, steady number of [id]: its constellation is always the same.
int caminoSeed(String id) {
  var h = 0x811c9dc5;
  for (final c in id.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// 0..1, always the same for the star [i] of [seed].
double _chance(int seed, int i) {
  var h = (seed ^ (i * 0x9e3779b1)) & 0xffffffff;
  h = ((h ^ (h >> 15)) * 0x2c1b3c6d) & 0xffffffff;
  h = ((h ^ (h >> 12)) * 0x297a2d39) & 0xffffffff;
  return (h ^ (h >> 15)) / 0xffffffff;
}

/// Where the star [i] is, of [stars] across [size]: up and down by turns,
/// each world in its own way.
Offset caminoStar(int seed, int i, double stars, Size size) {
  const side = 16.0;
  if (stars <= 1) return Offset(size.width / 2, size.height / 2);
  final step = (size.width - side * 2) / (stars - 1);
  // Many, close together: they follow a wave, or it would be a saw.
  final loose = ((step - 8) / 20).clamp(0.12, 1.0);
  final up = (i + seed).isEven ? -1 : 1;
  final wave = math.sin((i / (stars - 1) * 2.6 + _chance(seed, -1)) * math.pi);
  final y =
      0.5 +
      up * (0.1 + 0.28 * _chance(seed, i * 2)) * loose +
      0.3 * wave * (1 - loose);
  final shift = (_chance(seed, i * 2 + 1) - 0.5) * 0.4;
  return Offset(
    (side + (i + shift) * step).clamp(side, size.width - side),
    y * size.height,
  );
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required Animation<double> moving,
    required this.now,
    required this.goal,
    required this.seed,
    required this.fades,
    required this.color,
  }) : super(repaint: moving);

  final ({double at, double stars}) Function() now;
  final ({double at, double stars}) goal;
  final int seed;
  final bool fades;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final (:at, :stars) = now();
    final count = stars.ceil();
    final points = [
      for (var i = 0; i < count; i++) caminoStar(seed, i, stars, size),
    ];
    final step = stars <= 1 ? size.width : size.width / (stars - 1);
    // Many stars: smaller, so they don't touch.
    final scale = (step / 30).clamp(0.3, 1.0);
    final reached = at.floor();

    // How much of a star still to come shows.
    double shown(int i) {
      final arriving = (stars - i).clamp(0.0, 1.0);
      if (!fades) return arriving;
      return arriving * (1 - (i - at) / 4.2).clamp(0.0, 1.0);
    }

    final glow = Paint()
      ..strokeWidth = 5 * scale
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.16);
    final line = Paint()
      ..strokeWidth = math.max(1, 1.5 * scale)
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.9);
    final dots = Paint();
    for (var i = 0; i < count - 1; i++) {
      final a = points[i], b = points[i + 1];
      final part = (at - i).clamp(0.0, 1.0);
      if (part > 0) {
        final end = Offset.lerp(a, b, part)!;
        canvas
          ..drawLine(a, end, glow)
          ..drawLine(a, end, line);
      }
      if (part < 1) {
        dots.color = AppColors.luna.withValues(alpha: 0.3 * shown(i + 1));
        final length = (b - a).distance;
        final margin = 9 * scale;
        for (
          var d = math.max(margin, length * part);
          d < length - margin;
          d += 6
        ) {
          canvas.drawCircle(Offset.lerp(a, b, d / length)!, 0.8, dots);
        }
      }
    }

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < count; i++) {
      final p = points[i];
      // Lit as the light gets to it.
      final lit = (at - i + 1).clamp(0.0, 1.0);
      if (lit < 1) {
        ring.color = AppColors.luna.withValues(
          alpha: 0.5 * shown(i) * (1 - lit),
        );
        canvas.drawCircle(p, 3.6 * scale, ring);
      }
      if (lit > 0) {
        final near = i < reached - 1
            ? 0.0
            : (1 - (at - i).abs()).clamp(0.0, 1.0);
        paintCaminoStar(
          canvas,
          p,
          (3.1 + 2.1 * near) * scale * lit,
          color,
          glow: (scale < 0.6 && near == 0) ? 0 : 0.8 + 0.7 * near,
        );
        if (near > 0) {
          ring.color = color.withValues(alpha: 0.7 * near);
          canvas.drawCircle(p, 15 * math.max(scale, 0.6), ring);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.goal != goal ||
      old.seed != seed ||
      old.fades != fades ||
      old.color != color;
}

/// A star of a way: four points, its light around it.
void paintCaminoStar(
  Canvas canvas,
  Offset at,
  double r,
  Color color, {
  double glow = 1,
}) {
  if (glow > 0) {
    final reach = r * 4.2;
    canvas.drawCircle(
      at,
      reach,
      Paint()
        ..shader = ui.Gradient.radial(
          at,
          reach,
          [
            color.withValues(alpha: math.min(1, 0.5 * glow)),
            color.withValues(alpha: 0.12 * glow),
            color.withValues(alpha: 0),
          ],
          const [0, 0.45, 1],
        ),
    );
  }
  final waist = r * 0.22, tip = r * 2.1;
  final Offset(:dx, :dy) = at;
  final star = Path()
    ..moveTo(dx, dy - tip)
    ..quadraticBezierTo(dx + waist, dy - waist, dx + tip, dy)
    ..quadraticBezierTo(dx + waist, dy + waist, dx, dy + tip)
    ..quadraticBezierTo(dx - waist, dy + waist, dx - tip, dy)
    ..quadraticBezierTo(dx - waist, dy - waist, dx, dy - tip)
    ..close();
  canvas
    ..drawPath(star, Paint()..color = Color.lerp(color, Colors.white, 0.65)!)
    ..drawCircle(at, r * 0.62, Paint()..color = Colors.white);
}

/// What a stop is called: its name, or its number.
extension CaminoNames on AppLocalizations {
  String stopName(Camino camino, int index) =>
      camino.stops[index].name ?? caminoStop(index + 1);
}
