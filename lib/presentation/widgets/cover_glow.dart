import 'package:flutter/widgets.dart';

import 'sky/baked_paint.dart';

/// The soft light under a cover or poster, painted once and then only
/// drawn: a blurred shadow is blurred again on every frame it moves (a
/// grid arriving, a scroll), a dozen of them at once; this is one picture,
/// shared by every cover of the same size and color.
class CoverGlow extends StatelessWidget {
  const CoverGlow({
    super.key,
    required this.color,
    required this.radius,
    required this.child,
    this.blur = 18,
    this.spread = -6,
  });

  final Color color;

  /// The corner radius of what it glows under.
  final double radius;
  final double blur;
  final double spread;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: BakedPaint(
              painter: _GlowPainter(color, radius, blur, spread),
              bleed: blur * 1.5,
              maxScale: 1,
              cacheKey: ('coverGlow', color, radius, blur, spread),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.color, this.radius, this.blur, this.spread);

  final Color color;
  final double radius, blur, spread;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).inflate(spread);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(radius)),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          Shadow.convertRadiusToSigma(blur),
        ),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.blur != blur ||
      old.spread != spread;
}
