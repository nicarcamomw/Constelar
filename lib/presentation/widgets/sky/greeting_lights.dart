import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The Moon in the Earth's shadow: copper red.
const eclipseCopper = Color(0xFFE0784E);

/// A meteor crossing the corner of the sky: a small bright head and the
/// tail it leaves, thinning out behind it. For the greeting on a night of
/// a meteor shower.
class ShootingStarIcon extends StatelessWidget {
  const ShootingStarIcon({super.key, required this.color, this.size = 15});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _ShootingStarPainter(color),
  );
}

class _ShootingStarPainter extends CustomPainter {
  _ShootingStarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    // From the upper left, falling to the lower right.
    final head = Offset(s * 0.74, s * 0.70);
    final tail = Offset(s * 0.08, s * 0.10);
    final along = head - tail;
    final unit = along / along.distance;
    final side = Offset(-unit.dy, unit.dx);
    final w = s * 0.10;
    // The tail: a thin wedge, widest at the head, fading out behind.
    final wedge = Path()
      ..moveTo(tail.dx, tail.dy)
      ..lineTo(head.dx + side.dx * w, head.dy + side.dy * w)
      ..lineTo(head.dx - side.dx * w, head.dy - side.dy * w)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.85)],
        ).createShader(Rect.fromPoints(tail, head)),
    );
    // The head: a soft glow and a small four-pointed star.
    canvas.drawCircle(
      head,
      s * 0.2,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    final r = s * 0.22, k = r * 0.2;
    final star = Path()
      ..moveTo(head.dx, head.dy - r)
      ..quadraticBezierTo(head.dx + k, head.dy - k, head.dx + r, head.dy)
      ..quadraticBezierTo(head.dx + k, head.dy + k, head.dx, head.dy + r)
      ..quadraticBezierTo(head.dx - k, head.dy + k, head.dx - r, head.dy)
      ..quadraticBezierTo(head.dx - k, head.dy - k, head.dx, head.dy - r)
      ..close();
    canvas.drawPath(star, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ShootingStarPainter old) => old.color != color;
}

/// The Sun behind the Moon: a dark disc and the ring of light around it.
/// For the greeting on the day of an eclipse of the Sun.
class SolarEclipseIcon extends StatelessWidget {
  const SolarEclipseIcon({super.key, required this.color, this.size = 15});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _SolarEclipsePainter(color),
  );
}

class _SolarEclipsePainter extends CustomPainter {
  _SolarEclipsePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.62;
    // The corona: short rays, soft, all around.
    final rays = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * r * 1.3, c + d * r * 1.55, rays);
    }
    canvas
      ..drawCircle(
        c,
        r * 1.05,
        Paint()
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      )
      // The ring, and the Moon dark in front.
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.22
          ..color = color,
      )
      ..drawCircle(
        c,
        r * 0.89,
        Paint()..color = const Color(0xFF05060A).withValues(alpha: 0.85),
      );
  }

  @override
  bool shouldRepaint(_SolarEclipsePainter old) => old.color != color;
}
