import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/logic/festivity.dart';
import '../../../l10n/l10n.dart';

/// How [f] is called in the app's language.
String festivityName(AppLocalizations l, Festivity f) => switch (f) {
  Festivity.christmas => l.festivityChristmas,
  Festivity.newYear => l.festivityNewYear,
  Festivity.valentine => l.festivityValentine,
  Festivity.halloween => l.festivityHalloween,
};

/// An icon for [f] where only an icon fits (a filter's pill).
IconData festivityIcon(Festivity f) => switch (f) {
  Festivity.christmas => Icons.ac_unit_rounded,
  Festivity.newYear => Icons.celebration_rounded,
  Festivity.valentine => Icons.favorite_rounded,
  Festivity.halloween => Icons.nights_stay_rounded,
};

/// A festivity's own small drawing, in one [color] like the icons beside
/// it: a fir with its star, a firework, a heart, a pumpkin with its face
/// cut out.
class FestivityGlyph extends StatelessWidget {
  const FestivityGlyph(
    this.festivity, {
    super.key,
    required this.color,
    this.size = 20,
  });

  final Festivity festivity;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(festivity, color),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.festivity, this.color);
  final Festivity festivity;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a grid of 24, as the icons are.
    canvas.scale(size.shortestSide / 24);
    final p = Paint()
      ..color = color
      ..isAntiAlias = true;
    switch (festivity) {
      case Festivity.christmas:
        _fir(canvas, p);
      case Festivity.newYear:
        _firework(canvas, p);
      case Festivity.valentine:
        canvas.drawPath(heartPath(const Offset(12, 12.4), 9.4), p);
      case Festivity.halloween:
        _pumpkin(canvas, p);
    }
  }

  static void _fir(Canvas canvas, Paint p) {
    // Three tiers, each over the next, the lowest widest.
    final tree = Path();
    for (final (top, foot, half) in const [
      (5.2, 11.4, 4.0),
      (8.6, 15.8, 5.8),
      (12.4, 20.2, 7.6),
    ]) {
      tree
        ..moveTo(12, top)
        ..lineTo(12 + half, foot)
        ..quadraticBezierTo(12, foot + 1.2, 12 - half, foot)
        ..close();
    }
    canvas
      ..drawPath(tree, p)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(10.9, 19.6, 2.2, 3),
          const Radius.circular(0.8),
        ),
        p,
      )
      ..drawPath(_star(const Offset(12, 3.8), 3.2, 1.3), p);
  }

  static Path _star(Offset c, double r, double k) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5, d = i.isEven ? r : k;
      final at = c + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
    }
    return path..close();
  }

  static void _firework(Canvas canvas, Paint p) {
    const c = Offset(12, 12);
    final line = Paint()
      ..color = p.color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final d = Offset(math.cos(a), math.sin(a));
      canvas
        ..drawLine(c + d * 3.6, c + d * (i.isEven ? 7.6 : 6.4), line)
        ..drawCircle(c + d * (i.isEven ? 10.6 : 9.4), 1.05, p);
    }
  }

  static void _pumpkin(Canvas canvas, Paint p) {
    // The gourd: its ribs side by side, the face cut out of them.
    final body = [
      const Rect.fromLTRB(1.6, 7.4, 11.4, 21),
      const Rect.fromLTRB(12.6, 7.4, 22.4, 21),
      const Rect.fromLTRB(6.6, 6.4, 17.4, 21.4),
    ].fold(Path(), (all, r) => all..addOval(r));
    final face = Path()
      ..moveTo(8.6, 10.4)
      ..lineTo(10.6, 13.6)
      ..lineTo(6.4, 13.6)
      ..close()
      ..moveTo(15.4, 10.4)
      ..lineTo(17.6, 13.6)
      ..lineTo(13.4, 13.6)
      ..close()
      ..moveTo(5.8, 15.6)
      ..quadraticBezierTo(12, 17.6, 18.2, 15.6)
      ..quadraticBezierTo(16.4, 19.4, 12, 19.4)
      ..quadraticBezierTo(7.6, 19.4, 5.8, 15.6)
      ..close();
    canvas
      ..drawPath(Path.combine(PathOperation.difference, body, face), p)
      ..drawPath(
        Path()
          ..moveTo(10.8, 6.6)
          ..quadraticBezierTo(11.2, 3.6, 14.4, 2.4)
          ..lineTo(15.4, 4.2)
          ..quadraticBezierTo(13.4, 5, 13.2, 6.6)
          ..close(),
        p,
      );
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.festivity != festivity || old.color != color;
}

/// A heart around [c], [r] from its middle to its sides.
Path heartPath(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy + r * 0.92)
  ..cubicTo(
    c.dx - r * 1.5,
    c.dy - r * 0.05,
    c.dx - r * 0.95,
    c.dy - r * 1.25,
    c.dx,
    c.dy - r * 0.45,
  )
  ..cubicTo(
    c.dx + r * 0.95,
    c.dy - r * 1.25,
    c.dx + r * 1.5,
    c.dy - r * 0.05,
    c.dx,
    c.dy + r * 0.92,
  )
  ..close();
