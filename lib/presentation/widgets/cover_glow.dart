import 'package:flutter/widgets.dart';

import 'sky/baked_paint.dart';

/// The soft light under a cover or poster, painted once and then only
/// drawn: a blurred shadow is blurred again on every frame it moves (a
/// grid arriving, a scroll), a dozen of them at once; this is one picture,
/// baked in white and drawn in any color, shared by everything of the same
/// size.
class CoverGlow extends StatelessWidget {
  const CoverGlow({
    super.key,
    required this.color,
    required this.radius,
    required this.child,
    this.blur = 18,
    this.spread = -6,
    this.offset = Offset.zero,
  });

  final Color color;

  /// The corner radius of what it glows under.
  final double radius;
  final double blur;
  final double spread;

  /// Where the light falls, from under the child (a shadow cast downward).
  final Offset offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      // What it wraps keeps the very constraints it would have had.
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          left: offset.dx,
          right: -offset.dx,
          top: offset.dy,
          bottom: -offset.dy,
          child: IgnorePointer(
            child: LayoutBuilder(
              builder: (context, box) => BakedPaint(
                painter: _GlowPainter(radius, blur, spread),
                bleed: blur * 1.5,
                maxScale: 1,
                tint: color,
                cacheKey: (
                  'coverGlow',
                  radius,
                  blur,
                  spread,
                  box.maxWidth,
                  box.maxHeight,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.radius, this.blur, this.spread);

  final double radius, blur, spread;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).inflate(spread);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(radius)),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          Shadow.convertRadiusToSigma(blur),
        ),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.radius != radius || old.blur != blur || old.spread != spread;
}
