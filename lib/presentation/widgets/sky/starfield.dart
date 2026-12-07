import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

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
    with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  late final _Stars _stars = _Stars.of(widget.seed);

  @override
  void dispose() {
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

  _Stars(this.faint, this.bright) : halos = GlowBatch(bright.length);
  final List<_Star> faint;
  final List<_Star> bright;

  /// The bright stars' halos, stamped in one call (they used to be one
  /// blurred circle each, every frame).
  final GlowBatch halos;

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
      [for (var i = 0; i < 46; i++) star(0.8, 1.8)],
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

  static final _core = Paint();
  final _Stars stars;
  final SkyClock clock;
  final SkyPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    final core = _core;
    final bright = stars.bright;
    for (var i = 0; i < bright.length; i++) {
      final s = bright[i];
      final tw = 0.5 + 0.5 * math.sin(t * s.speed + s.phase);
      final c = _hue(s.hue, palette);
      stars.halos.set(i, s.x * w, s.y * h, s.r * 4.5, rgbOf(c), 0.3 * tw);
    }
    stars.halos.draw(canvas);
    for (final s in bright) {
      final tw = 0.5 + 0.5 * math.sin(t * s.speed + s.phase);
      core.color = _hue(s.hue, palette).withValues(alpha: 0.45 + 0.55 * tw);
      canvas.drawCircle(Offset(s.x * w, s.y * h), s.r * (0.8 + 0.3 * tw), core);
    }

    // A shooting star every ~9 s, crossing for 1.1 s.
    const period = 9.0, life = 1.1;
    final cycle = (t / period).floor();
    final local = t - cycle * period;
    if (local < life) {
      final rnd = math.Random(cycle * 31 + 5);
      final start = Offset(
        w * (0.2 + rnd.nextDouble() * 0.7),
        h * rnd.nextDouble() * 0.35,
      );
      final dir = Offset(-0.8, 0.45);
      final k = local / life;
      final head = start + dir * (w * 0.6 * k);
      final tail = head - dir * (w * 0.18);
      final fade = math.sin(k * math.pi);
      canvas.drawLine(
        tail,
        head,
        Paint()
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..shader = ui.Gradient.linear(tail, head, [
            AppColors.luna.withValues(alpha: 0),
            AppColors.luna.withValues(alpha: 0.9 * fade),
          ]),
      );
    }
  }

  @override
  bool shouldRepaint(_LivingSkyPainter old) =>
      old.stars != stars || old.clock != clock || old.palette != palette;
}
