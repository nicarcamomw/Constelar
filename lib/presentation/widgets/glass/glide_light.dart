import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../cover_glow.dart';
import '../sky/baked_paint.dart';

/// The light under the chosen one of a row of [count] (a tab, a status).
/// On a change it glides there like a drop
/// of liquid: the edge in front leaps ahead, the one behind catches up, so
/// it stretches on the way and settles round. One rounded rect and its glow,
/// painted; nothing is laid out or rebuilt while it moves.
class GlideLight extends StatefulWidget {
  const GlideLight({
    super.key,
    required this.index,
    required this.count,
    required this.color,
    this.vertical = false,
    this.radius = AppRadius.pill,
    this.stops,
  });

  final int index;

  /// How many places there are; between two whole numbers while a place
  /// is opening at the end (a status bar growing by one).
  final num count;
  final bool vertical;

  /// Its color; a change of it fades over.
  final Color color;
  final double radius;

  /// Where each place starts, and the last one ends, as fractions of the
  /// row: for places of different widths. None: all the same.
  final List<double>? stops;

  @override
  State<GlideLight> createState() => _GlideLightState();
}

class _GlideLightState extends State<GlideLight>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );
  late double _from = widget.index.toDouble();

  @override
  void didUpdateWidget(GlideLight old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    // From wherever it is now, even halfway through another glide.
    _from = _GlideLightPainter.span(
      _from,
      old.index.toDouble(),
      _move.value,
    ).$1;
    if (MediaQuery.disableAnimationsOf(context)) {
      _from = widget.index.toDouble();
      _move.value = 1;
    } else {
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: widget.color),
      duration: AppMotion.slow,
      builder: (context, color, _) => CustomPaint(
        painter: _GlideLightPainter(
          move: _move,
          from: _from,
          to: widget.index.toDouble(),
          count: widget.count,
          vertical: widget.vertical,
          color: color ?? widget.color,
          radius: widget.radius,
          stops: widget.stops,
        ),
      ),
    );
  }
}

class _GlideLightPainter extends CustomPainter {
  _GlideLightPainter({
    required this.move,
    required this.from,
    required this.to,
    required this.count,
    required this.vertical,
    required this.color,
    required this.radius,
    required this.stops,
  }) : super(repaint: move);

  final Animation<double> move;
  final double from, to;
  final num count;
  final bool vertical;
  final Color color;
  final double radius;
  final List<double>? stops;

  /// Where [place] (whole, or on the way between two) falls along the row,
  /// as a fraction of it.
  double _along(double place) {
    final s = stops;
    if (s == null) return place / count;
    final i = place.floor().clamp(0, s.length - 2);
    return s[i] + (s[i + 1] - s[i]) * (place - i);
  }

  static final _fill = Paint();
  static final _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;

  /// How far its glow is blurred, as a shadow's radius.
  static const _blur = 14.7;

  /// Where the light starts and ends, in tabs, [t] of the way from [from]
  /// to [to]: the leading edge on a quick curve, the trailing one on a
  /// slower one, so it stretches and then gathers.
  static (double, double) span(double from, double to, double t) {
    final lead = Curves.easeOutCubic.transform((t / 0.75).clamp(0.0, 1.0));
    final trail = Curves.easeInOutCubic.transform(
      ((t - 0.12) / 0.88).clamp(0.0, 1.0),
    );
    final a = from + (to - from) * (to >= from ? trail : lead);
    final b = from + (to - from) * (to >= from ? lead : trail);
    return (math.min(a, b), math.max(a, b) + 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (start, end) = span(from, to, move.value);
    final long = vertical ? size.height : size.width;
    final (a, b) = (_along(start) * long, _along(end) * long);
    final rect = vertical
        ? Rect.fromLTRB(0, a, size.width, b)
        : Rect.fromLTRB(a, 0, b, size.height);
    // A little slimmer while it stretches, as a drop thins out.
    final stretch = (end - start) - 1;
    final thin = 1 - 0.08 * stretch.clamp(0.0, 1.0);
    final shape = RRect.fromRectAndRadius(
      vertical
          ? Rect.fromCenter(
              center: rect.center,
              width: rect.width * thin,
              height: rect.height,
            )
          : Rect.fromCenter(
              center: rect.center,
              width: rect.width,
              height: rect.height * thin,
            ),
      Radius.circular(radius),
    );
    // Its glow, blurred once and then only laid: it's under the nav bar on
    // every screen, and the sky behind has it drawn again all the time.
    final box = shape.outerRect;
    final corner = math
        .max(0.0, math.min(radius, box.shortestSide / 2) - 4)
        .roundToDouble();
    layBaked(
      canvas,
      box,
      cacheKey: ('glide', corner, glowStep(box.width), glowStep(box.height)),
      painter: GlowPainter(corner, _blur, -4),
      scale: 1,
      bleed: _blur * 1.5,
      tint: color.withValues(alpha: 0.26),
    );
    canvas.drawRRect(
      shape,
      _fill
        ..shader = ui.Gradient.linear(
          shape.outerRect.topCenter,
          shape.outerRect.bottomCenter,
          [color.withValues(alpha: 0.26), color.withValues(alpha: 0.06)],
        ),
    );
    canvas.drawRRect(
      shape.deflate(0.5),
      _rim..color = color.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(_GlideLightPainter old) =>
      old.from != from ||
      old.to != to ||
      old.count != count ||
      old.vertical != vertical ||
      old.color != color ||
      old.radius != radius ||
      !listEquals(old.stops, stops) ||
      old.move != move;
}
