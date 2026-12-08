import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/sky/sky_theme.dart';
import 'baked_paint.dart';
import 'glow_batch.dart';
import 'sky_clock.dart';
import 'sky_palette.dart';
import 'sunny_sky.dart';

/// The sky behind every screen, in the ambiente around it: Tsuki's night
/// of stars or Sunny's warm dusk ([SunnySky]).
class Starfield extends StatelessWidget {
  const Starfield({super.key, this.seed = 7, this.ambiente});

  final int seed;

  /// Forces one sky (the reveal paints both); otherwise the ambiente around.
  final Ambiente? ambiente;

  @override
  Widget build(BuildContext context) =>
      switch (ambiente ?? AmbientScope.of(context)) {
        Ambiente.tsuki => TsukiStarfield(seed: seed),
        Ambiente.sunny => SunnySky(seed: seed),
      };
}

/// Tsuki's night. Two layers:
/// - a still one (gradient, nebulae, faint stars), painted once and cached;
/// - a living one (twinkling stars, a shooting star now and then), driven
///   by a single [SkyClock] that pauses in the background.
class TsukiStarfield extends StatefulWidget {
  const TsukiStarfield({super.key, this.seed = 7});

  final int seed;

  @override
  State<TsukiStarfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<TsukiStarfield>
    with TickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  late final _Stars _stars = _Stars.of(widget.seed);
  late final _ShootingClock _shooting = _ShootingClock(this, _clock);

  @override
  void dispose() {
    _shooting.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final palette = SkyPalette.of(SkyThemeScope.of(context));
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: BakedPaint(
            painter: _StillSkyPainter(_stars, palette),
            cacheKey: ('tsuki-still', widget.seed),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(
            painter: _LivingSkyPainter(_stars, _clock, palette),
          ),
        ),
        // Apart, on every frame of the screen while it flies: at the
        // sky's 30 it would stutter across.
        RepaintBoundary(
          child: CustomPaint(
            painter: _ShootingStarPainter(_shooting, palette.accent),
          ),
        ),
      ],
    );
  }
}

class _Star {
  const _Star(this.x, this.y, this.r, this.phase, this.speed, this.hue);
  final double x, y, r, phase, speed;

  /// 0 = white-blue, 1 = Seron, 2 = astral.
  final int hue;
}

/// Paints Tsuki's still sky ahead of time, for a screen of [size] in
/// [theme]: the first switch back to Tsuki then only draws it.
void prewarmTsukiSky(
  Size size,
  double devicePixelRatio,
  SkyTheme theme, {
  int seed = 7,
}) => BakedPaint.prewarm(
  cacheKey: ('tsuki-still', seed),
  painter: _StillSkyPainter(_Stars.of(seed), SkyPalette.of(theme)),
  size: size,
  devicePixelRatio: devicePixelRatio,
);

class _Stars {
  /// One set per seed, shared: the still sky's picture stays valid.
  static _Stars of(int seed) =>
      _cache.putIfAbsent(seed, () => _Stars.generate(seed));
  static final _cache = <int, _Stars>{};

  _Stars(this.faint, this.bright)
    : glows = GlowBatch(bright.length),
      heroes = [
        for (var i = 0; i < bright.length; i++)
          if (bright[i].r > 1.55) i,
      ] {
    spikes = GlowBatch(heroes.length, sprite: () => StarSprite.image);
  }
  final List<_Star> faint;

  /// The stars that twinkle, all drawn by [glows] in one call: each a hot
  /// core in its halo.
  final List<_Star> bright;
  final GlowBatch glows;

  /// The few brightest ([heroes], by index into [bright]) also wear four
  /// spikes of light, in one more call.
  final List<int> heroes;
  late final GlowBatch spikes;

  factory _Stars.generate(int seed) {
    final rnd = math.Random(seed);
    _Star star(double rMin, double rMax) {
      final h = rnd.nextDouble();
      return _Star(
        rnd.nextDouble(),
        rnd.nextDouble(),
        rMin + rnd.nextDouble() * (rMax - rMin),
        rnd.nextDouble() * math.pi * 2,
        0.4 + rnd.nextDouble() * 1.4,
        h < 0.72 ? 0 : (h < 0.9 ? 1 : 2),
      );
    }

    return _Stars(
      [for (var i = 0; i < 260; i++) star(0.3, 0.9)],
      [
        for (var i = 0; i < 46; i++) star(0.8, 1.8),
        // Smaller ones in between, so the whole sky breathes, not a few
        // points of it.
        for (var i = 0; i < 64; i++) star(0.45, 0.85),
      ],
    );
  }
}

Color _hue(int h, SkyPalette p) => switch (h) {
  1 => p.accent,
  2 => AppColors.astral,
  _ => AppColors.luna,
};

class _StillSkyPainter extends CustomPainter {
  _StillSkyPainter(this.stars, this.palette);
  final _Stars stars;
  final SkyPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Deep gradient: the void above, the abyss below.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          palette.gradient,
          const [0, 0.55, 1],
        ),
    );

    // Nebulae: big soft clouds of blue and violet.
    void nebula(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = ui.Gradient.radial(c, r, [
            color,
            color.withValues(alpha: 0),
          ]),
      );
    }

    final w = size.width, h = size.height;
    for (final n in palette.nebulae) {
      nebula(Offset(w * n.x, h * n.y), w * n.radius, n.color);
    }
    if (palette.aurora) _aurora(canvas, size);

    // Faint stars, still.
    final paint = Paint();
    for (final s in stars.faint) {
      paint.color = _hue(
        s.hue,
        palette,
      ).withValues(alpha: 0.25 + 0.35 * (s.r / 0.9));
      canvas.drawCircle(Offset(s.x * w, s.y * h), s.r, paint);
    }
  }

  /// Three wavering curtains of green and blue light hanging from the top.
  void _aurora(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const curtains = [
      (0.18, 0.30, Color(0x4024E0A8)),
      (0.42, 0.22, Color(0x333AA8FF)),
      (0.30, 0.38, Color(0x2E7FF5D0)),
    ];
    for (final (i, (top, depth, color)) in curtains.indexed) {
      final path = Path()..moveTo(-20, h * top);
      for (var x = 0.0; x <= w + 20; x += w / 12) {
        path.lineTo(
          x,
          h * top + math.sin(x / w * math.pi * (2 + i) + i) * h * 0.03,
        );
      }
      path
        ..lineTo(w + 20, h * (top + depth))
        ..lineTo(-20, h * (top + depth))
        ..close();
      final b = path.getBounds();
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(b.topCenter, b.bottomCenter, [
            color,
            color.withValues(alpha: 0),
          ])
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
  }

  @override
  bool shouldRepaint(_StillSkyPainter old) =>
      old.stars != stars || old.palette != palette;
}

class _LivingSkyPainter extends CustomPainter {
  _LivingSkyPainter(this.stars, this.clock, this.palette)
    : super(repaint: clock);

  final _Stars stars;
  final SkyClock clock;
  final SkyPalette palette;

  /// How bright a star is now, 0..1: two waves at once, so no two stars
  /// (and no two moments) twinkle alike.
  static double _twinkle(_Star s, double t) =>
      0.5 +
      0.32 * math.sin(t * s.speed + s.phase) +
      0.18 * math.sin(t * s.speed * 2.7 + s.phase * 1.9);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    final bright = stars.bright;
    // Every twinkling star, core and halo: one call.
    for (var i = 0; i < bright.length; i++) {
      final s = bright[i];
      final tw = _twinkle(s, t);
      stars.glows.set(
        i,
        s.x * w,
        s.y * h,
        s.r * (4.2 + 1.2 * tw),
        rgbOf(_hue(s.hue, palette)),
        0.28 + 0.6 * tw,
      );
    }
    stars.glows.draw(canvas);
    // The brightest flare into spikes as they peak: one more call.
    for (var j = 0; j < stars.heroes.length; j++) {
      final s = bright[stars.heroes[j]];
      final tw = _twinkle(s, t);
      final peak = math.max(0.0, tw - 0.35) / 0.65;
      stars.spikes.set(
        j,
        s.x * w,
        s.y * h,
        s.r * (7 + 4 * peak),
        rgbOf(_hue(s.hue, palette)),
        0.25 + 0.65 * peak,
      );
    }
    stars.spikes.draw(canvas);
  }

  @override
  bool shouldRepaint(_LivingSkyPainter old) =>
      old.stars != stars || old.clock != clock || old.palette != palette;
}

/// The shooting star's own clock: asleep between stars; while one flies
/// it ticks on every frame of the screen, on the sky's time.
class _ShootingClock extends ChangeNotifier {
  _ShootingClock(TickerProvider vsync, this.sky) {
    _ticker = vsync.createTicker(_tick);
    sky.addListener(_check);
  }

  final SkyClock sky;
  late final Ticker _ticker;

  static const period = 11.0, life = 1.6;

  /// The sky's time at this frame.
  double t = 0;

  static bool _flying(double t) {
    final local = t % period;
    // Woken a little early, so the first frame of a star isn't missed.
    return local < life || local > period - 0.08;
  }

  void _check() {
    if (!_ticker.isActive && sky.running && _flying(sky.t)) _ticker.start();
  }

  void _tick(Duration _) {
    t = sky.tAt(SchedulerBinding.instance.currentFrameTimeStamp);
    if (!sky.running || !_flying(t)) _ticker.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    sky.removeListener(_check);
    _ticker.dispose();
    super.dispose();
  }
}

class _ShootingStarPainter extends CustomPainter {
  _ShootingStarPainter(this.clock, this.light) : super(repaint: clock);

  final _ShootingClock clock;
  final Color light;

  static final _trail = Paint()..strokeCap = StrokeCap.round;
  static final _head = Paint();

  @override
  void paint(Canvas canvas, Size size) =>
      _shootingStar(canvas, size.width, size.height, clock.t);

  /// Now and then a shooting star: a bright head with a tail that thins
  /// and fades behind it, slow enough to follow.
  void _shootingStar(Canvas canvas, double w, double h, double t) {
    const period = _ShootingClock.period, life = _ShootingClock.life;
    final cycle = (t / period).floor();
    final local = t - cycle * period;
    if (local >= life) return;
    final rnd = math.Random(cycle * 31 + 5);
    final start = Offset(
      w * (0.25 + rnd.nextDouble() * 0.7),
      h * rnd.nextDouble() * 0.3,
    );
    const dir = Offset(-0.85, 0.5);
    final k = Curves.easeOutQuad.transform(local / life);
    final head = start + dir * (w * 0.55 * k);
    final tail = head - dir * (w * (0.08 + 0.16 * math.sin(k * math.pi)));
    final fade = math.sin(math.min(1.0, local / life * 1.15) * math.pi);
    canvas
      ..drawLine(
        tail,
        head,
        _trail
          ..strokeWidth = 3.2
          ..shader = ui.Gradient.linear(tail, head, [
            light.withValues(alpha: 0),
            light.withValues(alpha: 0.28 * fade),
          ]),
      )
      ..drawLine(
        tail,
        head,
        _trail
          ..strokeWidth = 1.1
          ..shader = ui.Gradient.linear(tail, head, [
            AppColors.luna.withValues(alpha: 0),
            AppColors.luna.withValues(alpha: 0.95 * fade),
          ]),
      )
      ..drawCircle(
        head,
        5,
        _head
          ..shader = ui.Gradient.radial(
            head,
            5,
            [
              AppColors.luna.withValues(alpha: 0.95 * fade),
              light.withValues(alpha: 0.35 * fade),
              light.withValues(alpha: 0),
            ],
            const [0, 0.35, 1],
          ),
      );
  }

  @override
  bool shouldRepaint(_ShootingStarPainter old) =>
      old.clock != clock || old.light != light;
}
