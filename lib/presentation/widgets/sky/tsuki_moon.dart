import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'sky_clock.dart';

/// Tsuki, the moon at the center of Constelar, drinking the Seron that
/// flows to her from every Controller in Asobi.
class TsukiMoon extends StatefulWidget {
  const TsukiMoon({super.key, this.size = 160, this.flow = 1});

  final double size;

  /// 0..1: how strong the Seron stream is (e.g. this week's play).
  final double flow;

  @override
  State<TsukiMoon> createState() => _TsukiMoonState();
}

class _TsukiMoonState extends State<TsukiMoon>
    with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = widget.size * 2.2;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: box,
        child: CustomPaint(
          painter: _MoonPainter(_clock, widget.size / 2, widget.flow),
        ),
      ),
    );
  }
}

class _MoonPainter extends CustomPainter {
  _MoonPainter(this.clock, this.radius, this.flow) : super(repaint: clock);
  final SkyClock clock;
  final double radius;
  final double flow;

  static final _particles = List.generate(48, (i) {
    final r = math.Random(i * 97 + 3);
    return (
      angle: r.nextDouble() * math.pi * 2,
      speed: 0.10 + r.nextDouble() * 0.18,
      offset: r.nextDouble(),
      size: 0.8 + r.nextDouble() * 1.6,
      spin: (r.nextDouble() - 0.5) * 1.2,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final c = size.center(Offset.zero);
    final breathe = 1 + 0.025 * math.sin(t * 0.8);

    // Outer aura.
    final aura = radius * 2.0 * breathe;
    canvas.drawCircle(
      c,
      aura,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          aura,
          [
            AppColors.seron.withValues(alpha: 0.22 * (0.6 + 0.4 * flow)),
            AppColors.astral.withValues(alpha: 0.06),
            const Color(0x00000000),
          ],
          const [0.35, 0.7, 1],
        ),
    );

    // Seron flowing inward in gentle spirals.
    final maxR = size.width / 2;
    final dot = Paint();
    final glow = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    for (final p in _particles) {
      final k = ((t * p.speed + p.offset) % 1.0); // 0 = far, 1 = arrives
      final dist = radius * 1.05 + (maxR - radius * 1.05) * (1 - k);
      final a = p.angle + p.spin * k * 2;
      final pos = c + Offset(math.cos(a), math.sin(a)) * dist;
      final alpha = math.sin(k * math.pi) * (0.35 + 0.65 * flow);
      final r = p.size * (1.3 - k * 0.6);
      glow.color = AppColors.seron.withValues(alpha: alpha * 0.35);
      canvas.drawCircle(pos, r * 2.4, glow);
      dot.color = Color.lerp(
        AppColors.seron,
        AppColors.luna,
        0.4,
      )!.withValues(alpha: alpha);
      canvas.drawCircle(pos, r, dot);
    }

    // The moon's body: pale light, blue shadow at the lower right.
    final body = Rect.fromCircle(center: c, radius: radius);
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          c + Offset(-radius * 0.35, -radius * 0.4),
          radius * 1.6,
          const [
            Color(0xFFF2F6FF),
            Color(0xFFC3D3FA),
            Color(0xFF6F88C9),
            Color(0xFF16244D),
          ],
          const [0, 0.3, 0.7, 1],
        ),
    );

    // Maria: soft darker patches, drifting slowly.
    canvas.save();
    canvas.clipPath(Path()..addOval(body));
    final rot = t * 0.02;
    final maria = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.03);
    for (final (dx, dy, r, a) in const [
      (-0.25, -0.1, 0.26, 0.28),
      (0.2, 0.25, 0.2, 0.24),
      (0.32, -0.3, 0.11, 0.22),
      (-0.05, 0.45, 0.13, 0.18),
      (-0.45, 0.3, 0.09, 0.2),
      (0.05, -0.5, 0.07, 0.16),
    ]) {
      final o =
          Offset(
            dx * math.cos(rot) - dy * math.sin(rot),
            dx * math.sin(rot) + dy * math.cos(rot),
          ) *
          radius;
      maria.color = const Color(0xFF3A4E86).withValues(alpha: a);
      canvas.drawCircle(c + o, r * radius, maria);
    }
    // Inner glow where the Seron is stored.
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          radius,
          [
            AppColors.seron.withValues(alpha: 0.0),
            AppColors.seron.withValues(alpha: 0.20 + 0.08 * math.sin(t * 1.3)),
          ],
          const [0.55, 1],
        ),
    );
    canvas.restore();

    // Rim light.
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.seron.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_MoonPainter old) =>
      old.radius != radius || old.flow != flow || old.clock != clock;
}
