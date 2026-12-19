import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// How far along, as a ring: a faint track all round and, from the top,
/// clockwise, one plain stroke with round ends as far as [value] (0 to 1)
/// goes. No glow, no spark: quiet enough to sit beside any number.
///
/// It moves to a new [value] by itself; only its paint follows.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.color,
    this.size = 56,
    this.stroke = 5,
    this.child,
  });

  final double value;
  final Color color;
  final double size;
  final double stroke;

  /// What sits inside it (its number).
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0.0, 1.0)),
      duration: AppMotion.slow,
      curve: AppMotion.enter,
      child: child == null ? null : Center(child: child),
      builder: (context, v, child) => CustomPaint(
        painter: ProgressRingPainter(v, color: color, stroke: stroke),
        child: child,
      ),
    ),
  );
}

/// The ring's paint, for a box of its own: the track, then the stroke.
class ProgressRingPainter extends CustomPainter {
  ProgressRingPainter(
    this.value, {
    required this.color,
    required this.stroke,
    this.track = 0.16,
  });

  final double value;
  final Color color;
  final double stroke;

  /// How much of [color] the track has.
  final double track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(rect, paint..color = color.withValues(alpha: track));
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * math.min(value, 1),
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(ProgressRingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.stroke != stroke ||
      old.track != track;
}
