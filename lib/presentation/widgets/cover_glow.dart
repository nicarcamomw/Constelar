import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'sky/baked_paint.dart';

/// The soft light under a cover or poster, painted once and then only
/// drawn: a blurred shadow is blurred again on every frame it moves (a
/// grid arriving, a scroll), a dozen of them at once; this is one picture,
/// baked in white and drawn in any color, shared by everything of the same
/// size.
///
/// Sizes within a step of each other share one picture, stretched: a box
/// that changes size as it moves (the nav bar drawing in, a cover flying to
/// its ficha) is painted a few times in all, not on each frame, and a grid
/// of nearly equal tiles is painted once.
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
                painter: GlowPainter(radius, blur, spread),
                bleed: blur * 1.5,
                maxScale: 1,
                tint: color,
                stretch: true,
                cacheKey: (
                  'coverGlow',
                  radius,
                  blur,
                  spread,
                  glowStep(box.maxWidth),
                  glowStep(box.maxHeight),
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

/// Sizes a sixth apart or less fall on the same step: a soft light
/// stretched that little looks the same.
int glowStep(double v) =>
    v.isFinite && v > 1 ? (math.log(v) / _stepLog).round() : 0;
final _stepLog = math.log(1.18);

/// A box's blurred shadow, in white: baked, then drawn in any color.
class GlowPainter extends CustomPainter {
  const GlowPainter(
    this.radius,
    this.blur,
    this.spread, [
    this.style = BlurStyle.normal,
  ]);

  final double radius, blur, spread;
  final BlurStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).inflate(spread);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(radius)),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..maskFilter = MaskFilter.blur(
          style,
          Shadow.convertRadiusToSigma(blur),
        ),
    );
  }

  @override
  bool shouldRepaint(GlowPainter old) =>
      old.radius != radius ||
      old.blur != blur ||
      old.spread != spread ||
      old.style != style;
}

/// Lays a box's soft light on [canvas] under [box], from its picture. For
/// one on its way to [full], its size: the picture is that one's all along.
void layGlow(
  Canvas canvas,
  Rect box, {
  required double radius,
  required double blur,
  required Color color,
  required Size full,
}) => layBaked(
  canvas,
  box,
  cacheKey: (
    'glow',
    radius.round(),
    blur,
    0.0,
    BlurStyle.normal,
    1.0,
    glowStep(full.width),
    glowStep(full.height),
  ),
  painter: GlowPainter(radius, blur, 0),
  scale: 1,
  bleed: blur * 1.5,
  tint: color,
  full: full,
);
