import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// The white wall of the largest tumulto: what's told on it is written over
/// its light. Before it, the golden grass and the row of stones where people
/// sit to watch.
abstract final class WallColors {
  /// The wall in the light of Sunny, and its edge further from it.
  static const lit = Color(0xFFFBF1DE);
  static const shade = Color(0xFFE9D3B0);

  /// Words on the lit wall.
  static const ink = Color(0xFF2B1A12);
  static const inkDim = Color(0xFF6B4A35);

  /// The kicker over them: the sun, deep enough to be read on white.
  static const inkSol = Color(0xFF9A4A0C);
}

/// A piece of the wall to write on: lit cream, or with the light down.
class WallSheet extends StatelessWidget {
  const WallSheet({
    super.key,
    required this.child,
    this.dim = false,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
  });

  final Widget child;
  final bool dim;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SheetPainter(dim),
    child: Padding(padding: padding, child: child),
  );
}

/// Its edge isn't quite straight and a faint weave crosses it: closer to a
/// cloth than to a wall, for whoever looks twice.
class _SheetPainter extends CustomPainter {
  const _SheetPainter(this.dim);
  final bool dim;

  static Path outline(Size size) {
    const r = 10.0;
    double sag(double t) => 1.6 * math.sin(t * math.pi * 3);
    final w = size.width, h = size.height;
    final path = Path()..moveTo(r, 0);
    for (var i = 1; i <= 8; i++) {
      final t = i / 8;
      path.lineTo(r + (w - 2 * r) * t, sag(t));
    }
    path
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h);
    for (var i = 1; i <= 8; i++) {
      final t = i / 8;
      path.lineTo(w - r - (w - 2 * r) * t, h + sag(1 - t));
    }
    return path
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = outline(size);
    final rect = Offset.zero & size;
    if (!dim) {
      // A plain rounded box: its blur is worked out by a formula, where any
      // other shape's is done pixel by pixel. A chapter is many screens tall.
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        Paint()
          ..color = SunnyColors.sol.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topRight,
          Offset(0, math.min(size.height, size.width * 1.6)),
          dim
              ? const [Color(0xF0241413), Color(0xF0150A0C)]
              : const [WallColors.lit, WallColors.shade],
        ),
    );
    // The weave: threads a few points apart, barely there. One pattern that
    // repeats, not a line drawn for each.
    final thread = (dim ? Colors.white : const Color(0xFF8A5A2B)).withValues(
      alpha: dim ? 0.018 : 0.045,
    );
    final none = thread.withValues(alpha: 0);
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(0, 5),
          [none, none, thread, thread],
          const [0, 0.88, 0.88, 1],
          TileMode.repeated,
        ),
    );
    if (dim) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = SunnyColors.sol.withValues(alpha: 0.18),
      );
    }
  }

  @override
  bool shouldRepaint(_SheetPainter old) => old.dim != dim;
}

/// The meadow under the wall, seen from behind those who watch: seven stones
/// in a row, [seated] of them taken from the sides in. The one in the middle
/// waits: it's only taken with [middle].
class WallMeadow extends StatelessWidget {
  const WallMeadow({
    super.key,
    required this.seated,
    this.middle = false,
    this.height = 92,
  });

  final int seated;
  final bool middle;
  final double height;

  /// The stones that fill up, in order; the middle one apart.
  static const maxSeated = 6;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size(double.infinity, height),
        painter: _MeadowPainter(seated.clamp(0, maxSeated), middle),
      ),
    ),
  );
}

class _MeadowPainter extends CustomPainter {
  const _MeadowPainter(this.seated, this.middle);
  final int seated;
  final bool middle;

  /// Which stone each newcomer takes, never the middle one (3).
  static const _order = [1, 5, 2, 4, 0, 6];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    double hill(double x) =>
        h * 0.34 - h * 0.14 * math.sin(math.pi * x / w) + 2 * math.sin(x / 23);

    final ground = Path()..moveTo(0, h);
    for (var x = 0.0; x <= w; x += 6) {
      ground.lineTo(x, hill(x));
    }
    ground
      ..lineTo(w, hill(w))
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      ground,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, h * 0.1),
          Offset(0, h),
          const [Color(0xFF8A5522), Color(0xFF3A1D12), Color(0x000B0609)],
          const [0, 0.5, 1],
        ),
    );

    // The golden grass, lit on its tips.
    final rnd = math.Random(11);
    final blades = Path(), bright = Path();
    final count = (w / 2.6).round();
    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * w;
      final y = hill(x) + rnd.nextDouble() * h * 0.3;
      final tall = 5 + rnd.nextDouble() * 8;
      final lean = (rnd.nextDouble() - 0.5) * 6;
      (i % 4 == 0 ? bright : blades)
        ..moveTo(x, y)
        ..quadraticBezierTo(x, y - tall * 0.6, x + lean, y - tall);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1;
    canvas
      ..drawPath(blades, stroke..color = const Color(0x99B9772E))
      ..drawPath(bright, stroke..color = const Color(0xCCFFC66B));

    final taken = {..._order.take(seated), if (middle) 3};
    final gap = math.min(w / 7.6, 58.0);
    for (var i = 0; i < 7; i++) {
      final x = w / 2 + (i - 3) * gap;
      _place(canvas, Offset(x, hill(x) + h * 0.26), i, taken.contains(i));
    }
  }

  void _place(Canvas canvas, Offset at, int i, bool taken) {
    // Each one of its own size: no two people sit the same.
    final s = const [0.94, 1.08, 0.86, 1.0, 1.12, 0.9, 1.02][i];
    const dark = Color(0xFF1C0D0C);
    const rim = Color(0xFFFFCF87);
    final stone = Rect.fromCenter(center: at, width: 30, height: 13);
    canvas
      ..drawOval(stone, Paint()..color = const Color(0xFF4A2C1F))
      ..drawArc(
        stone.deflate(0.6),
        math.pi * 1.05,
        math.pi * 0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          // The middle one, worn bright by whoever waited on it.
          ..color = rim.withValues(alpha: i == 3 ? 0.9 : 0.4),
      );
    if (!taken) return;
    final body = Path()
      ..moveTo(at.dx - 11 * s, at.dy)
      ..cubicTo(
        at.dx - 12 * s,
        at.dy - 17 * s,
        at.dx - 7 * s,
        at.dy - 22 * s,
        at.dx,
        at.dy - 22 * s,
      )
      ..cubicTo(
        at.dx + 7 * s,
        at.dy - 22 * s,
        at.dx + 12 * s,
        at.dy - 17 * s,
        at.dx + 11 * s,
        at.dy,
      )
      ..close();
    final head = Rect.fromCircle(
      center: Offset(at.dx, at.dy - 27 * s),
      radius: 6.4 * s,
    );
    final fill = Paint()..color = dark;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = rim.withValues(alpha: 0.7);
    canvas
      ..drawPath(body, fill)
      ..drawOval(head, fill)
      // The light they look at, on their outline.
      ..drawArc(head, math.pi * 1.1, math.pi * 0.8, false, edge)
      ..drawArc(
        Rect.fromCircle(center: Offset(at.dx, at.dy - 11 * s), radius: 11 * s),
        math.pi * 1.12,
        math.pi * 0.76,
        false,
        edge,
      );
  }

  @override
  bool shouldRepaint(_MeadowPainter old) =>
      old.seated != seated || old.middle != middle;
}
