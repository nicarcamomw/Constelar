import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/library_providers.dart';
import '../../state/seron_providers.dart';
import '../sky/baked_paint.dart';
import '../sky/sky_clock.dart';

/// From this hour a streak whose today doesn't count yet is at risk (as
/// the chip says).
const _lateHour = 20;

/// The streak, low on the sky behind every tab: an ember glow along the
/// horizon that grows with the days, quickly at first and slower after,
/// with one ember for each day (up to a few dozen). Dimmer while today
/// still waits; late at night, if today still doesn't count, it breathes
/// slowly, like coals about to go out. Nothing without a streak.
///
/// Painted once into a picture, again only when the streak changes; the
/// breathing only fades that picture (no painting on any frame).
class RachaHorizon extends ConsumerWidget {
  const RachaHorizon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (days, today) = ref.watch(
      rachaProvider.select((r) => (r.length, r.today)),
    );
    if (days == 0) return const SizedBox.shrink();
    // Read again at each hour turn: at 20 h a streak still waiting is at
    // risk.
    ref.watch(hourTurnProvider);
    final late = ref.read(clockProvider)().hour >= _lateHour;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          heightFactor: horizonHeight,
          widthFactor: 1,
          child: HorizonGlow(days: days, lit: today, atRisk: !today && late),
        ),
      ),
    );
  }

  /// How much of the screen, from the bottom, the horizon can reach.
  static const horizonHeight = 0.42;
}

/// The horizon itself, for [days] of streak: [lit] when today counts,
/// breathing when [atRisk].
class HorizonGlow extends StatefulWidget {
  const HorizonGlow({
    super.key,
    required this.days,
    required this.lit,
    required this.atRisk,
  });

  final int days;
  final bool lit, atRisk;

  @override
  State<HorizonGlow> createState() => _HorizonGlowState();
}

class _HorizonGlowState extends State<HorizonGlow>
    with SingleTickerProviderStateMixin {
  // Only alive while at risk: a lit or waiting horizon asks for no frames.
  // On the sky's beat (see [SkyBreath]): it lies behind every tab, so a
  // ticker of its own redrew the whole screen on every vsync.
  SkyClock? _clock;
  Animation<double>? _fade;

  void _sync() {
    final breathe = widget.atRisk && !MediaQuery.disableAnimationsOf(context);
    if (breathe && _clock == null) {
      final c = _clock = SkyClock(this);
      _fade = SkyBreath(c, period: 5.6, low: 0.45);
    } else if (!breathe && _clock != null) {
      _clock!.dispose();
      _clock = _fade = null;
    }
    _clock?.attach(context);
  }

  @override
  void dispose() {
    _clock?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _sync();
    Widget glow([double opacity = 1]) => BakedPaint(
      // Soft light: a picture at the screen's own density is wasted.
      maxScale: 1,
      painter: HorizonPainter(
        days: widget.days,
        warmth: widget.lit ? 1 : (widget.atRisk ? 0.8 : 0.62),
      ),
      // Breathing lays the picture fainter: no opacity layer over a third
      // of the screen on every frame.
      opacity: opacity,
    );
    final fade = _fade;
    return RepaintBoundary(
      child: fade == null
          ? glow()
          : AnimatedBuilder(
              animation: fade,
              builder: (context, _) => glow(fade.value),
            ),
    );
  }
}

/// The glow and its embers, at the bottom of the box.
class HorizonPainter extends CustomPainter {
  HorizonPainter({required this.days, required this.warmth});

  final int days;

  /// How warm it burns: 1 lit, less while today waits.
  final double warmth;

  /// The most embers shown: past that the glow says the rest.
  static const maxEmbers = 36;

  /// How grown it is for [days], 0..1: a week is near half, a hundred days
  /// all of it.
  static double grownOf(int days) =>
      (math.log(1 + days) / math.log(101)).clamp(0.0, 1.0);

  static const _ember = Color(0xFFFF7A2F);
  static const _coal = Color(0xFFD9432A);
  static const _flame = Color(0xFFFFB25E);
  static const _spark = Color(0xFFFFE2B8);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final k = grownOf(days);

    // An ellipse of light rising from below the edge, wider and higher as
    // the streak grows.
    void ellipse(
      Offset c,
      double rx,
      double ry,
      List<Color> colors,
      List<double> stops,
    ) {
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(1, ry / rx);
      canvas.drawCircle(
        Offset.zero,
        rx,
        Paint()..shader = ui.Gradient.radial(Offset.zero, rx, colors, stops),
      );
      canvas.restore();
    }

    final base = Offset(w / 2, h * 1.06);
    final a = (0.1 + 0.16 * k) * warmth;
    ellipse(
      base,
      w * (0.7 + 0.35 * k),
      h * (0.4 + 0.6 * k),
      [
        _ember.withValues(alpha: a),
        _coal.withValues(alpha: a * 0.45),
        _coal.withValues(alpha: 0),
      ],
      const [0, 0.5, 1],
    );
    // A hotter seam right along the edge.
    ellipse(
      Offset(w / 2, h * 1.02),
      w * (0.5 + 0.2 * k),
      h * (0.08 + 0.06 * k),
      [
        _flame.withValues(alpha: (0.14 + 0.14 * k) * warmth),
        _flame.withValues(alpha: 0),
      ],
      const [0, 1],
    );

    // An ember for each day, low and scattered, the newest the brightest.
    // Fixed places (a seeded scatter), so a new day only adds one.
    final rnd = math.Random(29);
    final n = math.min(days, maxEmbers);
    final reach = h * (0.18 + 0.4 * k);
    final halo = Paint();
    final core = Paint();
    for (var i = 0; i < maxEmbers; i++) {
      final x = rnd.nextDouble() * w;
      final up = math.pow(rnd.nextDouble(), 1.7).toDouble();
      final r = 0.6 + rnd.nextDouble() * 0.9;
      final flicker = 0.6 + rnd.nextDouble() * 0.4;
      if (i >= n) continue;
      final y = h - 4 - up * reach;
      // Fainter as they rise, newer ones a little brighter.
      final newness = n == 1 ? 1.0 : 0.65 + 0.35 * i / (n - 1);
      final alpha = (1 - up * 0.75) * flicker * newness * warmth;
      final c = Offset(x, y);
      halo.shader = ui.Gradient.radial(c, r * 6, [
        _ember.withValues(alpha: 0.32 * alpha),
        _ember.withValues(alpha: 0),
      ]);
      canvas.drawCircle(c, r * 6, halo);
      core.color = Color.lerp(
        _flame,
        _spark,
        1 - up,
      )!.withValues(alpha: 0.85 * alpha);
      canvas.drawCircle(c, r, core);
    }
  }

  @override
  bool shouldRepaint(HorizonPainter old) =>
      old.days != days || old.warmth != warmth;
}
