import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'sky_clock.dart';

/// The sky behind every screen. Two layers:
/// - a still one (gradient, nebulae, faint stars), painted once and cached;
/// - a living one (twinkling stars, a shooting star now and then), driven
///   by a single [SkyClock] that pauses in the background.
class Starfield extends StatefulWidget {
  const Starfield({super.key, this.seed = 7});

  final int seed;

  @override
  State<Starfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<Starfield> with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  late final _Stars _stars = _Stars.generate(widget.seed);

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _StillSkyPainter(_stars))),
        RepaintBoundary(child: CustomPaint(painter: _LivingSkyPainter(_stars, _clock))),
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

class _Stars {
  _Stars(this.faint, this.bright);
  final List<_Star> faint;
  final List<_Star> bright;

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

Color _hue(int h) => switch (h) {
      1 => AppColors.seron,
      2 => AppColors.astral,
      _ => AppColors.luna,
    };

class _StillSkyPainter extends CustomPainter {
  _StillSkyPainter(this.stars);
  final _Stars stars;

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
          const [AppColors.vacio, Color(0xFF060B1A), AppColors.abismo],
          const [0, 0.55, 1],
        ),
    );

    // Nebulae: big soft clouds of blue and violet.
    void nebula(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()..shader = ui.Gradient.radial(c, r, [color, color.withValues(alpha: 0)]),
      );
    }

    final w = size.width, h = size.height;
    nebula(Offset(w * 0.85, h * 0.12), w * 0.9, AppColors.nebulosa.withValues(alpha: 0.55));
    nebula(Offset(w * 0.05, h * 0.55), w * 0.8, AppColors.astral.withValues(alpha: 0.10));
    nebula(Offset(w * 0.7, h * 0.95), w * 0.9, AppColors.seronDeep.withValues(alpha: 0.10));

    // Faint stars, still.
    final paint = Paint();
    for (final s in stars.faint) {
      paint.color = _hue(s.hue).withValues(alpha: 0.25 + 0.35 * (s.r / 0.9));
      canvas.drawCircle(Offset(s.x * w, s.y * h), s.r, paint);
    }
  }

  @override
  bool shouldRepaint(_StillSkyPainter old) => old.stars != stars;
}

class _LivingSkyPainter extends CustomPainter {
  _LivingSkyPainter(this.stars, this.clock) : super(repaint: clock);
  final _Stars stars;
  final SkyClock clock;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    final core = Paint();
    final halo = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    for (final s in stars.bright) {
      final tw = 0.5 + 0.5 * math.sin(t * s.speed + s.phase);
      final c = _hue(s.hue);
      final p = Offset(s.x * w, s.y * h);
      halo.color = c.withValues(alpha: 0.25 * tw);
      canvas.drawCircle(p, s.r * 3, halo);
      core.color = c.withValues(alpha: 0.45 + 0.55 * tw);
      canvas.drawCircle(p, s.r * (0.8 + 0.3 * tw), core);
    }

    // A shooting star every ~9 s, crossing for 1.1 s.
    const period = 9.0, life = 1.1;
    final cycle = (t / period).floor();
    final local = t - cycle * period;
    if (local < life) {
      final rnd = math.Random(cycle * 31 + 5);
      final start = Offset(w * (0.2 + rnd.nextDouble() * 0.7), h * rnd.nextDouble() * 0.35);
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
          ..shader = ui.Gradient.linear(
            tail,
            head,
            [AppColors.luna.withValues(alpha: 0), AppColors.luna.withValues(alpha: 0.9 * fade)],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_LivingSkyPainter old) => old.stars != stars || old.clock != clock;
}
