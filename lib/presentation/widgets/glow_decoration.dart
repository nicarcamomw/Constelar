import 'package:flutter/widgets.dart';

import 'cover_glow.dart';
import 'sky/baked_paint.dart';

/// A [BoxDecoration] whose shadows are pictures: each is blurred once, in
/// white, and from then on only drawn, in its color. A live shadow is blurred
/// again on every frame the screen draws, and on a page with the sky moving
/// behind that's every frame there is.
///
/// Used just as a [BoxDecoration]. Boxes of nearly the same size share a
/// picture (see [CoverGlow]).
class GlowDecoration extends BoxDecoration {
  const GlowDecoration({
    super.color,
    super.border,
    super.borderRadius,
    super.boxShadow,
    super.gradient,
    super.shape,
  });

  /// The shadows' corners, where they can be drawn from a picture: all four
  /// the same (or a circle). Null where not: then they're drawn live.
  double? get _corner {
    if (shape == BoxShape.circle) return double.infinity;
    final r = borderRadius;
    if (r == null) return 0;
    if (r is! BorderRadius) return null;
    final c = r.topLeft;
    return c.x == c.y &&
            r.topRight == c &&
            r.bottomLeft == c &&
            r.bottomRight == c
        ? c.x
        : null;
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    final corner = _corner;
    final shadows = boxShadow;
    if (corner == null || shadows == null || shadows.isEmpty) {
      return super.createBoxPainter(onChanged);
    }
    return _GlowBoxPainter(
      shadows,
      corner,
      shape == BoxShape.circle,
      BoxDecoration(
        color: color,
        border: border,
        borderRadius: borderRadius,
        gradient: gradient,
        shape: shape,
      ).createBoxPainter(onChanged),
      onChanged,
    );
  }
}

class _GlowBoxPainter extends BoxPainter {
  _GlowBoxPainter(
    this.shadows,
    this.corner,
    this.circle,
    this.rest,
    super.onChanged,
  );

  final List<BoxShadow> shadows;
  final double corner;
  final bool circle;

  /// Everything but the shadows.
  final BoxPainter rest;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    if (!size.isEmpty) {
      var box = offset & size;
      if (circle) {
        box = Rect.fromCircle(
          center: box.center,
          radius: size.shortestSide / 2,
        );
      }
      for (final s in shadows) {
        if (s.color.a > 0) _lay(canvas, box.shift(s.offset), s, configuration);
      }
    }
    rest.paint(canvas, offset, configuration);
  }

  void _lay(Canvas canvas, Rect box, BoxShadow s, ImageConfiguration on) {
    final radius = corner.isFinite ? corner : box.shortestSide / 2;
    // One cut out where the box is keeps the box's edge, sharp: at the
    // screen's own pixels, and only for this very size.
    final sharp = s.blurStyle != BlurStyle.normal;
    final scale = sharp ? on.devicePixelRatio ?? 2 : 1.0;
    layBaked(
      canvas,
      box,
      cacheKey: (
        'glow',
        radius.round(),
        s.blurRadius,
        s.spreadRadius,
        s.blurStyle,
        scale,
        sharp ? box.width : glowStep(box.width),
        sharp ? box.height : glowStep(box.height),
      ),
      painter: GlowPainter(radius, s.blurRadius, s.spreadRadius, s.blurStyle),
      scale: scale,
      bleed: s.blurRadius * 1.5 + (s.spreadRadius > 0 ? s.spreadRadius : 0),
      tint: s.color,
    );
  }

  @override
  void dispose() {
    rest.dispose();
    super.dispose();
  }
}
