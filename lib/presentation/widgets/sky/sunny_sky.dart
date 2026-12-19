import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import 'baked_paint.dart';
import 'glow_batch.dart';
import 'sky_clock.dart';
import 'sky_parallax.dart';
import 'starfield.dart' show SkyHour;

/// Sunny's sky behind every screen: a warm dusk lit by a sun just beyond the
/// top-right corner. Same two layers as the [Starfield]:
/// - a still one (gradient, glows, faint stars), painted once;
/// - a living one (two fans of sun rays swaying against each other, and
///   golden dust rising), driven by a single [SkyClock] that pauses in the
///   background and with reduced motion.
///
/// Per frame it costs three images and one atlas call: nothing is
/// built or allocated while it moves.
///
/// Its light follows the real hour, barely ([SunnyHour]): rose at dawn,
/// golden by day, its own dusk in the evening, deeper at night.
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

  /// Where a finger is on the sky (the shell's sky only), so the dust can
  /// part around it.
  final _touch = _Touch();
  bool _listening = false;

  /// The hour's light, checked every few minutes (painted again only when
  /// its quarter hour changes it).
  SunnyHour _hour = SunnyHour.at(SkyHour.clock());
  late final Timer _hourTimer = Timer.periodic(const Duration(minutes: 3), (_) {
    final next = SunnyHour.at(SkyHour.clock());
    if (next != _hour && mounted) setState(() => _hour = next);
  });

  void _onPointer(PointerEvent e) {
    if (e is! PointerDownEvent && e is! PointerMoveEvent) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    _touch
      ..at = box.globalToLocal(e.position)
      ..lastT = _clock.t;
  }

  @override
  void initState() {
    super.initState();
    _hourTimer; // starts it
    if (widget.parallax) {
      _listening = true;
      GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    }
  }

  @override
  void dispose() {
    _hourTimer.cancel();
    if (_listening) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    }
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final still = RepaintBoundary(
      child: BakedPaint(
        painter: _StillSunnyPainter(widget.seed, _hour),
        cacheKey: ('sunny-still', widget.seed),
        screen: true,
      ),
    );
    final living = RepaintBoundary(
      child: CustomPaint(
        painter: _LivingSunnyPainter(
          _motes,
          _clock,
          _rays,
          _touch,
          _hour.stars,
        ),
      ),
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
    painter: _StillSunnyPainter(seed, SunnyHour.at(SkyHour.clock())),
    size: size,
    devicePixelRatio: devicePixelRatio,
  );
  _RayCache.shared.ensure(size);
}

/// Where the sun stands, as fractions of the screen: just off the top-right.
const _sunX = 0.82, _sunY = -0.06;

/// The light of the hour on Sunny's sky, kept faint: its dusk is still
/// the sky, the hour only leans on it. Rose low down at dawn, a golden
/// lift and a stronger sun by day, its own dusk in the evening, a deeper
/// night with more stars out after. Eased between, in steps of a quarter
/// hour: each step is too small to see, the day's turn is not.
class SunnyHour {
  const SunnyHour({
    this.veil = _none,
    this.low = _none,
    this.sun = 1,
    this.stars = 1,
  });

  /// Over the top of the sky (light or shade), and a glow along the bottom.
  final Color veil, low;

  /// How bright the sun's glow is, and the stars still out, against dusk.
  final double sun, stars;

  static const _none = Color(0x00000000);

  static const dusk = SunnyHour();
  static const night = SunnyHour(
    veil: Color(0x1A040108),
    sun: 0.72,
    stars: 1.3,
  );
  static const dawn = SunnyHour(
    veil: Color(0x08FFB0C0),
    low: Color(0x14FF7E9D),
    sun: 0.9,
    stars: 0.65,
  );
  static const day = SunnyHour(
    veil: Color(0x0CFFC46A),
    low: Color(0x0AFFB547),
    sun: 1.22,
    stars: 0.45,
  );

  /// Through the day: when each light is full (hours), eased between.
  static const _turns = [
    (0.0, night),
    (4.5, night),
    (6.5, dawn),
    (8.5, day),
    (16.0, day),
    (18.5, dusk),
    (20.5, dusk),
    (22.5, night),
    (24.0, night),
  ];

  /// The light at [now], in steps of a quarter hour.
  static SunnyHour at(DateTime now) {
    final h = now.hour + (now.minute ~/ 15) / 4;
    for (var i = 1; i < _turns.length; i++) {
      final (to, b) = _turns[i];
      if (h > to) continue;
      final (from, a) = _turns[i - 1];
      final t = to == from ? 1.0 : (h - from) / (to - from);
      return lerp(a, b, Curves.easeInOut.transform(t.clamp(0.0, 1.0)));
    }
    return night;
  }

  static SunnyHour lerp(SunnyHour a, SunnyHour b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    double num(double x, double y) => ((x + (y - x) * t) * 100).round() / 100;
    return SunnyHour(
      veil: Color.lerp(a.veil, b.veil, t)!,
      low: Color.lerp(a.low, b.low, t)!,
      sun: num(a.sun, b.sun),
      stars: num(a.stars, b.stars),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SunnyHour &&
      other.veil == veil &&
      other.low == low &&
      other.sun == sun &&
      other.stars == stars;

  @override
  int get hashCode => Object.hash(veil, low, sun, stars);
}

class _StillSunnyPainter extends CustomPainter {
  _StillSunnyPainter(this.seed, [this.hour = SunnyHour.dusk]);
  final int seed;
  final SunnyHour hour;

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
    // The hour leaning on it: a veil over the top, light or shade.
    if (hour.veil.a > 0) {
      final top = Rect.fromLTWH(0, 0, w, h * 0.6);
      canvas.drawRect(
        top,
        Paint()
          ..shader = ui.Gradient.linear(top.topCenter, top.bottomCenter, [
            hour.veil,
            hour.veil.withValues(alpha: 0),
          ]),
      );
    }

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
    glow(sun, w * 1.25, SunnyColors.sol.withValues(alpha: 0.20 * hour.sun));
    glow(sun, w * 0.55, SunnyColors.corazon.withValues(alpha: 0.10 * hour.sun));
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
    if (hour.low.a > 0) glow(Offset(w * 0.5, h * 1.1), w * 1.15, hour.low);

    // A few warm stars still out, fading toward the horizon.
    final rnd = math.Random(seed * 13 + 5);
    final star = Paint();
    for (var i = 0; i < 90; i++) {
      final y = math.pow(rnd.nextDouble(), 1.8) * 0.55;
      star.color = const Color(0xFFFFE6CC).withValues(
        alpha: math.min(
          1,
          (0.10 + rnd.nextDouble() * 0.35) * (1 - y / 0.55) * hour.stars,
        ),
      );
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, y * h),
        0.3 + rnd.nextDouble() * 0.7,
        star,
      );
    }
  }

  @override
  bool shouldRepaint(_StillSunnyPainter old) =>
      old.seed != seed || old.hour != hour;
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
/// A finger on the sky: where it last was, and when (the sky's time).
class _Touch {
  Offset? at;
  double lastT = -100;

  /// How strongly the dust still parts, 0..1: full while the finger moves,
  /// fading over a second and a half after it stops or lifts.
  double energy(double t) {
    final k = 1 - (t - lastT) / 1.5;
    return k <= 0 ? 0 : Curves.easeOut.transform(k.clamp(0.0, 1.0));
  }
}

/// A few warm stars still out in the dusk, low and faint, twinkling.
class _WarmStars {
  _WarmStars(math.Random rnd, this.count)
    : x = List.generate(count, (_) => rnd.nextDouble()),
      y = List.generate(count, (_) => math.pow(rnd.nextDouble(), 1.5) * 0.42),
      r = List.generate(count, (_) => 0.6 + rnd.nextDouble() * 0.9),
      phase = List.generate(count, (_) => rnd.nextDouble() * math.pi * 2),
      speed = List.generate(count, (_) => 0.4 + rnd.nextDouble() * 1.6),
      halos = GlowBatch(count),
      cores = GlowBatch(count, sprite: () => CoreSprite.image);

  final int count;
  final List<double> x, r, phase, speed;
  final List<num> y;
  final GlowBatch halos, cores;

  void paint(Canvas canvas, double w, double h, double t, double bright) {
    for (var i = 0; i < count; i++) {
      final tw =
          0.55 +
          0.3 * math.sin(t * speed[i] + phase[i]) +
          0.15 * math.sin(t * speed[i] * 2.6 + phase[i] * 1.7);
      final px = x[i] * w, py = y[i] * h;
      // Fainter toward the bright side of the sky, where the sun is.
      final dim = math.min(1.0, (1 - 0.6 * x[i]) * bright);
      halos.set(i, px, py, r[i] * (3 + 1.5 * tw), 0xFFD6A8, 0.18 * tw * dim);
      cores.set(i, px, py, r[i] * (1 + 0.4 * tw), 0xFFF2DD, 0.7 * tw * dim);
    }
    halos.draw(canvas);
    cores.draw(canvas);
  }
}

class _Motes {
  _Motes(this.far, this.near, this.stars);

  final _Dust far, near;
  final _WarmStars stars;

  factory _Motes.generate(int seed) {
    final rnd = math.Random(seed * 7 + 1);
    final hues = [
      rgbOf(SunnyColors.sol),
      rgbOf(SunnyColors.corazon),
      rgbOf(SunnyColors.alba),
    ];
    return _Motes(
      // Far sparks: tiny, many, slow.
      _Dust.generate(rnd, hues, 64, rise: 0.006, size: 0.45, spread: 0.75),
      // A few nearer embers: a touch bigger and quicker, never a disc
      // over what's read.
      _Dust.generate(rnd, hues, 10, rise: 0.009, size: 0.9, spread: 0.7),
      _WarmStars(rnd, 16),
    );
  }
}

/// Specks of warm light: each a sharp, nearly white point (a [CoreSprite])
/// in a faint halo of its color, as a spark is seen, not a blurred blob.
/// Two atlas draws for all of them, from buffers made once.
class _Dust {
  _Dust(
    this.x,
    this.y,
    this.speed,
    this.drift,
    this.phase,
    this.r,
    this.rgb,
    this.hot,
    this.halos,
    this.cores,
  );

  final List<double> x, y, speed, drift, phase, r;
  final List<int> rgb, hot;
  final GlowBatch halos, cores;

  factory _Dust.generate(
    math.Random rnd,
    List<int> hues,
    int count, {
    required double rise,
    required double size,
    required double spread,
  }) {
    List<double> list(double Function() f) => List.generate(count, (_) => f());
    final rgb = List.generate(count, (_) {
      final h = rnd.nextDouble();
      return hues[h < 0.62 ? 0 : (h < 0.88 ? 1 : 2)];
    });
    // The core: its color halfway to white, hot but still warm.
    int whiter(int c, int shift) =>
        ((((c >> shift) & 0xFF) + 255) ~/ 2) << shift;
    return _Dust(
      list(rnd.nextDouble),
      list(rnd.nextDouble),
      list(() => rise + rnd.nextDouble() * rise * 2.4),
      list(() => 0.004 + rnd.nextDouble() * 0.018),
      list(() => rnd.nextDouble() * math.pi * 2),
      list(() => size + rnd.nextDouble() * spread),
      rgb,
      [for (final c in rgb) whiter(c, 16) | whiter(c, 8) | whiter(c, 0)],
      GlowBatch(count),
      GlowBatch(count, sprite: () => CoreSprite.image),
    );
  }

  /// Rises, sways, twinkles ([twinkle] how much), and fades in and out at
  /// the top and bottom. [halo] is how far its glow reaches, in core
  /// radii, at [haloAlpha].
  void paint(
    Canvas canvas,
    double w,
    double h,
    double t, {
    required double alpha,
    required double twinkle,
    double halo = 6,
    double haloAlpha = 0.3,
    Offset? touch,
    double energy = 0,
    double push = 0,
  }) {
    const reach = 120.0;
    for (var i = 0; i < cores.length; i++) {
      final k = (y[i] - t * speed[i]) % 1.0;
      final sway = math.sin(t * 0.35 + phase[i]) * drift[i];
      var px = (x[i] + sway) * w;
      var py = k * h;
      // Parted gently around a finger, gliding back once it's gone.
      if (touch != null && energy > 0) {
        final d = Offset(px, py) - touch;
        final dist = d.distance;
        if (dist < reach && dist > 0.01) {
          final f = 1 - dist / reach;
          final by = push * energy * f * f;
          px += d.dx / dist * by;
          py += d.dy / dist * by;
        }
      }
      final edge = math.min(1.0, math.min(k, 1 - k) * 6);
      final tw =
          1 -
          twinkle *
              (0.5 +
                  0.3 * math.sin(t * 1.7 + phase[i] * 3) +
                  0.2 * math.sin(t * 4.1 + phase[i] * 5));
      final a = alpha * tw * edge;
      // The core sprite's hard edge sits at about half its radius.
      cores.set(i, px, py, r[i] * 2, hot[i], a);
      halos.set(i, px, py, r[i] * halo, rgb[i], a * haloAlpha);
    }
    halos.draw(canvas);
    cores.draw(canvas);
  }
}

class _LivingSunnyPainter extends CustomPainter {
  _LivingSunnyPainter(
    this.motes,
    this.clock,
    this.rays,
    this.touch, [
    this.stars = 1,
  ]) : super(repaint: clock);

  /// How bright the stars still out are at this hour ([SunnyHour.stars]).
  final double stars;

  final _Motes motes;
  final SkyClock clock;
  final _RayCache rays;
  final _Touch touch;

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

    // A few warm stars still out, low in the dusk.
    motes.stars.paint(canvas, w, h, t, stars);

    // Dust: far sparks that twinkle, then the near specks over them; both
    // part around a finger (the near ones more, being closer).
    final energy = touch.energy(t);
    motes.far.paint(
      canvas,
      w,
      h,
      t,
      alpha: 0.8,
      twinkle: 0.6,
      halo: 6,
      haloAlpha: 0.45,
      touch: touch.at,
      energy: energy,
      push: 26,
    );
    motes.near.paint(
      canvas,
      w,
      h,
      t,
      alpha: 0.7,
      twinkle: 0.25,
      halo: 7,
      haloAlpha: 0.3,
      touch: touch.at,
      energy: energy,
      push: 44,
    );
  }

  @override
  bool shouldRepaint(_LivingSunnyPainter old) =>
      old.motes != motes ||
      old.clock != clock ||
      old.rays != rays ||
      old.touch != touch ||
      old.stars != stars;
}
