import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import 'baked_paint.dart';
import 'glow_batch.dart';
import 'sky_clock.dart';
import 'sky_parallax.dart';

/// Sunny's sky behind every screen: a warm dusk lit by a sun just beyond the
/// top-right corner. Same two layers as the [Starfield]:
/// - a still one (gradient, glows, faint stars), painted once;
/// - a living one (two fans of sun rays swaying against each other, and
///   golden dust rising), driven by a single [SkyClock] that pauses in the
///   background and with reduced motion.
///
/// Per frame it costs three images and one atlas call: nothing is
/// built or allocated while it moves.
class SunnySky extends StatefulWidget {
  const SunnySky({super.key, this.seed = 7, this.parallax = false});

  final int seed;

  /// Its layers follow Inicio's scroll at their own depth (the shell's sky).
  final bool parallax;

  @override
  State<SunnySky> createState() => _SunnySkyState();
}

class _SunnySkyState extends State<SunnySky>
    with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  late final _Motes _motes = _Motes.generate(widget.seed);
  // Shared by every Sunny sky and kept: coming back to Sunny doesn't paint
  // the rays again.
  final _rays = _RayCache.shared;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final still = RepaintBoundary(
      child: BakedPaint(
        painter: _StillSunnyPainter(widget.seed),
        cacheKey: ('sunny-still', widget.seed),
        screen: true,
      ),
    );
    final living = RepaintBoundary(
      child: CustomPaint(painter: _LivingSunnyPainter(_motes, _clock, _rays)),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.parallax) ...[
          ParallaxLayer(depth: 0.04, reach: 28, child: still),
          ParallaxLayer(depth: 0.09, reach: 60, child: living),
        ] else ...[
          still,
          living,
        ],
      ],
    );
  }
}

/// Paints Sunny's still sky and its rays ahead of time, for a screen of
/// [size]: the first switch to Sunny then only draws them.
void prewarmSunnySky(Size size, double devicePixelRatio, {int seed = 7}) {
  BakedPaint.prewarm(
    cacheKey: ('sunny-still', seed),
    painter: _StillSunnyPainter(seed),
    size: size,
    devicePixelRatio: devicePixelRatio,
  );
  _RayCache.shared.ensure(size);
}

/// Where the sun stands, as fractions of the screen: just off the top-right.
const _sunX = 0.82, _sunY = -0.06;

class _StillSunnyPainter extends CustomPainter {
  _StillSunnyPainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width, h = size.height;

    // Dusk: violet night above, an ember horizon below.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          const [Color(0xFF0B0610), Color(0xFF14090F), Color(0xFF24100D)],
          const [0, 0.55, 1],
        ),
    );

    void glow(Offset c, double r, Color color) => canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, [
          color,
          color.withValues(alpha: 0),
        ]),
    );

    final sun = Offset(w * _sunX, h * _sunY);
    glow(sun, w * 1.25, SunnyColors.sol.withValues(alpha: 0.20));
    glow(sun, w * 0.55, SunnyColors.corazon.withValues(alpha: 0.10));
    glow(
      Offset(w * 0.02, h * 0.58),
      w * 0.85,
      SunnyColors.alba.withValues(alpha: 0.08),
    );
    glow(
      Offset(w * 0.5, h * 1.08),
      w * 0.95,
      SunnyColors.solDeep.withValues(alpha: 0.14),
    );

    // A few warm stars still out, fading toward the horizon.
    final rnd = math.Random(seed * 13 + 5);
    final star = Paint();
    for (var i = 0; i < 90; i++) {
      final y = math.pow(rnd.nextDouble(), 1.8) * 0.55;
      star.color = const Color(0xFFFFE6CC)
          .withValues(alpha: (0.10 + rnd.nextDouble() * 0.35) * (1 - y / 0.55));
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, y * h),
        0.3 + rnd.nextDouble() * 0.7,
        star,
      );
    }
  }

  @override
  bool shouldRepaint(_StillSunnyPainter old) => old.seed != seed;
}

/// Two fans of rays, painted once per screen size into small images and
/// only rotated after: a soft image costs the GPU far less each frame than
/// the wedges' gradient over half the screen.
class _RayCache {
  static final shared = _RayCache();

  Size? _size;
  ui.Image? a, b;

  /// Where a fan lies around the sun, in logical pixels.
  Rect bounds = Rect.zero;

  /// The rays are soft light: half the logical pixels is plenty.
  static const _scale = 0.5;

  void ensure(Size size) {
    if (size == _size) return;
    dispose();
    _size = size;
    final length = size.longestSide * 1.5;
    // The wedges point down and to the left of the sun, a little past
    // straight left.
    bounds = Rect.fromLTRB(-length, -length * 0.08, length * 0.02, length);
    a = _fan(length, 9, 1);
    b = _fan(length, 7, 2);
  }

  /// [count] thin wedges from the origin toward the lower left.
  ui.Image _fan(double length, int count, int seed) {
    final rnd = math.Random(seed * 31);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(_scale)
      ..translate(-bounds.left, -bounds.top);
    // Faint and soft-edged: light in the air, not stripes on the screen.
    // The blur costs nothing each frame, it's baked into the image.
    final paint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
      ..shader = ui.Gradient.radial(
        Offset.zero,
        length,
        [
          SunnyColors.sol.withValues(alpha: 0.065),
          SunnyColors.sol.withValues(alpha: 0.022),
          SunnyColors.sol.withValues(alpha: 0),
        ],
        const [0, 0.4, 1],
      );
    final path = Path();
    for (var i = 0; i < count; i++) {
      final angle =
          math.pi * (0.55 + 0.45 * (i + rnd.nextDouble() * 0.6) / count);
      final half = 0.012 + rnd.nextDouble() * 0.03;
      final len = length * (0.55 + rnd.nextDouble() * 0.45);
      path
        ..moveTo(0, 0)
        ..lineTo(math.cos(angle - half) * len, math.sin(angle - half) * len)
        ..lineTo(math.cos(angle + half) * len, math.sin(angle + half) * len)
        ..close();
    }
    canvas.drawPath(path, paint);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (bounds.width * _scale).ceil(),
      (bounds.height * _scale).ceil(),
    );
    picture.dispose();
    return image;
  }

  /// Draws [image] where its fan lies, the canvas already at the sun.
  void draw(Canvas canvas, ui.Image image) => canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    bounds,
    _light,
  );

  static final _light = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.low;

  void dispose() {
    a?.dispose();
    b?.dispose();
    a = b = null;
    _size = null;
  }
}

/// Golden dust rising toward the sun, at two depths: fine sparks far off
/// that twinkle, and a few big soft specks close to the eye, out of focus,
/// that drift slower across the view. One atlas call for each.
class _Motes {
  _Motes(this.far, this.near);

  final _Dust far, near;

  factory _Motes.generate(int seed) {
    final rnd = math.Random(seed * 7 + 1);
    final hues = [
      rgbOf(SunnyColors.sol),
      rgbOf(SunnyColors.corazon),
      rgbOf(SunnyColors.alba),
    ];
    return _Motes(
      _Dust.generate(rnd, hues, 56, rise: 0.006, size: 0.7, spread: 1.9),
      _Dust.generate(
        rnd,
        hues,
        12,
        rise: 0.003,
        size: 5,
        spread: 6,
        sprite: () => BokehSprite.image,
      ),
    );
  }
}

class _Dust {
  _Dust(
    this.x,
    this.y,
    this.speed,
    this.drift,
    this.phase,
    this.r,
    this.rgb,
    this.batch,
  );

  final List<double> x, y, speed, drift, phase, r;
  final List<int> rgb;
  final GlowBatch batch;

  factory _Dust.generate(
    math.Random rnd,
    List<int> hues,
    int count, {
    required double rise,
    required double size,
    required double spread,
    ui.Image Function()? sprite,
  }) {
    List<double> list(double Function() f) => List.generate(count, (_) => f());
    return _Dust(
      list(rnd.nextDouble),
      list(rnd.nextDouble),
      list(() => rise + rnd.nextDouble() * rise * 2.4),
      list(() => 0.004 + rnd.nextDouble() * 0.018),
      list(() => rnd.nextDouble() * math.pi * 2),
      list(() => size + rnd.nextDouble() * spread),
      List.generate(count, (_) {
        final h = rnd.nextDouble();
        return hues[h < 0.62 ? 0 : (h < 0.88 ? 1 : 2)];
      }),
      GlowBatch(count, sprite: sprite),
    );
  }

  /// Rises, sways, twinkles ([twinkle] how much), and fades in and out at
  /// the top and bottom.
  void paint(
    Canvas canvas,
    double w,
    double h,
    double t, {
    required double glow,
    required double alpha,
    required double twinkle,
  }) {
    for (var i = 0; i < batch.length; i++) {
      final k = (y[i] - t * speed[i]) % 1.0;
      final sway = math.sin(t * 0.35 + phase[i]) * drift[i];
      final px = (x[i] + sway) * w;
      final edge = math.min(1.0, math.min(k, 1 - k) * 6);
      final tw =
          1 -
          twinkle *
              (0.5 +
                  0.3 * math.sin(t * 1.7 + phase[i] * 3) +
                  0.2 * math.sin(t * 4.1 + phase[i] * 5));
      batch.set(i, px, k * h, r[i] * glow, rgb[i], alpha * tw * edge);
    }
    batch.draw(canvas);
  }
}

class _LivingSunnyPainter extends CustomPainter {
  _LivingSunnyPainter(this.motes, this.clock, this.rays)
    : super(repaint: clock);

  final _Motes motes;
  final SkyClock clock;
  final _RayCache rays;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    rays.ensure(size);

    // Rays: two fans swaying against each other, so the light shimmers.
    final sun = Offset(w * _sunX, h * _sunY);
    canvas
      ..save()
      ..translate(sun.dx, sun.dy)
      ..rotate(math.sin(t * 0.07) * 0.045);
    rays.draw(canvas, rays.a!);
    canvas
      ..restore()
      ..save()
      ..translate(sun.dx, sun.dy)
      ..rotate(0.03 - math.sin(t * 0.05 + 1.3) * 0.06);
    rays.draw(canvas, rays.b!);
    canvas.restore();

    // Dust: far sparks that twinkle, then the near specks over them.
    motes.far.paint(canvas, w, h, t, glow: 4, alpha: 0.7, twinkle: 0.6);
    motes.near.paint(canvas, w, h, t, glow: 1, alpha: 0.22, twinkle: 0.15);
  }

  @override
  bool shouldRepaint(_LivingSunnyPainter old) =>
      old.motes != motes || old.clock != clock || old.rays != rays;
}
