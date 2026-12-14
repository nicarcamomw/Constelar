import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/logic/body_tone.dart';
import 'celestial.dart';
import 'moon_phase.dart';
import 'sky_clock.dart';

/// Tsuki, the moon at the center of Constelar, drinking the Seron that
/// flows to her from every Controller in Asobi.
///
/// Drawn by the GPU (`shaders/tsuki.frag`) from the real Moon: NASA's color
/// and elevation maps, her near side held still, craters that catch a light
/// that drifts, earthshine on her night side, rocks of space tumbling round
/// her and, in her [TsukiLook.magica] look, the Seron she keeps. When
/// [interactive], a tap sends a wave of light and a burst of Seron out of
/// where she was touched, pushing the rocks out a little, and a horizontal
/// drag turns her under the finger (her light stays where it is). Where the GPU program can't run, the canvas version below
/// stands in.
class TsukiMoon extends StatefulWidget {
  const TsukiMoon({
    super.key,
    this.size = 160,
    this.flow = 1,
    this.interactive = false,
    this.look = TsukiLook.magica,
    this.motion,
    this.dust = true,
    this.half,
    this.rocks,
    this.phase,
    this.south = false,
    this.tone = BodyTone.none,
  });

  final double size;

  /// The real Moon, or the real Moon with her Seron.
  final TsukiLook look;

  /// 0..1: how strong the Seron stream is (e.g. this week's play).
  final double flow;

  /// Answers taps and drags (off where the moon sits inside a pannable sky).
  final bool interactive;

  /// Turns with this instead of on its own: two bodies that share it move as
  /// one.
  final CelestialMotion? motion;

  /// The light flowing into it.
  final bool dust;

  /// Only its side this way from the middle shows (see
  /// [CelestialShaderPainter.half]).
  final CelestialHalf? half;

  /// How far out her rocks have come (0..1), for a moon they're thrown off
  /// of; null for one that always had them.
  final Animation<double>? rocks;

  /// Where she is in her month (see [moonPhase]): lit as the real Moon is
  /// then, seen from the [south] or the north. Null for her own light, a
  /// fat crescent from the left that drifts a little.
  final double? phase;
  final bool south;

  /// The hour's tone over her colors (see [BodyTone.moonAt]); her own when
  /// none.
  final BodyTone tone;

  @override
  State<TsukiMoon> createState() => _TsukiMoonState();
}

class _TsukiMoonState extends State<TsukiMoon>
    with SingleTickerProviderStateMixin {
  /// uSun's place among the program's floats: after uRock and uIndex.
  static const _sunUniform = CelestialShaderPainter.firstOwnUniform + 5;

  late final SkyClock _clock = SkyClock(this);
  // She holds still, her near side to us, while the rocks go round her;
  // a drag turns her and she stays where she was left.
  late final _motion = widget.motion ?? CelestialMotion(_clock, speed: 0);
  final _shader = CelestialShaders.tsuki?.fragmentShader();
  static final _rocks = MoonRocks();
  final _burst = Burst(
    colors: const [AppColors.seron, AppColors.luna, AppColors.astral],
  );
  // The Seron reaching her: a fine, close stream along her rim, not dots
  // scattered over the sky around her (among real stars they read as
  // clutter). Fewer, smaller, softer, starting just off her edge.
  static final _inflow = Inflow(
    count: 22,
    seed: 3,
    colors: const [AppColors.seron, AppColors.luna, AppColors.astral],
    weights: const [0.6, 0.3, 0.1],
    reach: 1.75,
    scale: 2.1,
    strength: 0.6,
  );

  @override
  void dispose() {
    if (widget.motion == null) _motion.dispose();
    _clock.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final box = widget.size * 2.2;
    final radius = widget.size / 2;
    return CelestialGestures(
      motion: _motion,
      radius: radius,
      label: 'Tsuki',
      enabled: widget.interactive,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: box,
          // Her maps may still be on their way: she redraws when they come.
          child: ValueListenableBuilder(
            valueListenable: CelestialShaders.ready,
            builder: (context, _, _) {
              final shader = _shader;
              final maps = shader == null ? null : CelestialShaders.tsukiMaps();
              return CustomPaint(
                painter: shader == null || maps == null
                    ? _MoonPainter(
                        _clock,
                        radius,
                        widget.flow,
                        phase: widget.phase,
                        south: widget.south,
                      )
                    : CelestialShaderPainter(
                        shader: shader,
                        style: widget.look == TsukiLook.magica ? 1 : 0,
                        bind: (shader, t) {
                          final phase = widget.phase;
                          final sun = phase == null
                              ? (
                                  x: -0.86 + 0.07 * math.sin(t * 0.05),
                                  y: -0.28,
                                  z: 0.43,
                                )
                              : moonSunlight(phase, south: widget.south);
                          shader
                            ..setImageSampler(
                              0,
                              maps.$1,
                              filterQuality: FilterQuality.low,
                            )
                            ..setImageSampler(
                              1,
                              maps.$2,
                              filterQuality: FilterQuality.low,
                            )
                            ..setFloat(_sunUniform, sun.x)
                            ..setFloat(_sunUniform + 1, sun.y)
                            ..setFloat(_sunUniform + 2, sun.z)
                            ..setFloat(_sunUniform + 3, widget.tone.r)
                            ..setFloat(_sunUniform + 4, widget.tone.g)
                            ..setFloat(_sunUniform + 5, widget.tone.b)
                            ..setFloat(_sunUniform + 6, widget.tone.wash);
                        },
                        clock: _clock,
                        motion: _motion,
                        radius: radius,
                        flow: widget.flow,
                        inflow: widget.dust ? _inflow : null,
                        burst: _burst,
                        half: widget.half,
                        extra: (canvas, center, paint) => _rocks.paint(
                          canvas,
                          center,
                          shader,
                          paint,
                          t: _motion.now,
                          r: radius,
                          wave: _motion.wave,
                          out: widget.rocks?.value ?? 1,
                          half: widget.half?.light,
                        ),
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MoonPainter extends CustomPainter {
  _MoonPainter(
    this.clock,
    this.radius,
    this.flow, {
    this.phase,
    this.south = false,
  }) : super(repaint: clock);
  final SkyClock clock;
  final double radius;
  final double flow;
  final double? phase;
  final bool south;

  // Few and close, as the GPU version (see _inflow).
  static final _particles = List.generate(22, (i) {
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
    final maxR = math.min(size.width / 2, radius * 1.75);
    final dot = Paint();
    final glow = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    for (final p in _particles) {
      final k = ((t * p.speed + p.offset) % 1.0); // 0 = far, 1 = arrives
      final dist = radius * 1.05 + (maxR - radius * 1.05) * (1 - k);
      final a = p.angle + p.spin * k * 2;
      final pos = c + Offset(math.cos(a), math.sin(a)) * dist;
      final alpha = math.sin(k * math.pi) * (0.35 + 0.65 * flow) * 0.6;
      final r = p.size * (1.3 - k * 0.6) * 0.7;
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

    // Maria: soft darker patches. She holds still.
    canvas.save();
    canvas.clipPath(Path()..addOval(body));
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
      final o = Offset(dx, dy) * radius;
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
    // Her night side, as the real Moon's tonight, with a soft edge.
    final phase = this.phase;
    if (phase != null) {
      canvas.drawPath(
        moonShadow(c, radius + 1, phase, south: south),
        Paint()
          ..color = const Color(0xFF0A1230).withValues(alpha: 0.86)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.04),
      );
    }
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
      old.radius != radius ||
      old.flow != flow ||
      old.clock != clock ||
      old.phase != phase ||
      old.south != south;
}

/// The rocks going round her: where each one is at a moment, worked out
/// once a frame here instead of once per pixel on the GPU (the shader only
/// asks whether a pixel falls on one). Their paths never change: they are
/// drawn once, from the same hash the shader uses for their looks.
class MoonRocks {
  MoonRocks() {
    for (var i = 0; i < count; i++) {
      final fi = i + 1.0;
      _reach[i] = 1.32 + 0.62 * _hash(fi * 3.1);
      _speed[i] = 0.045 + 0.055 * _hash(fi * 5.7);
      _start[i] = _hash(fi * 7.3) * 6.2832;
      _squash[i] = 0.12 + 0.3 * _hash(fi * 9.1);
      _tilt[i] = (_hash(fi * 11.9) - 0.5) * 0.7 - 0.25;
      final h = _hash(fi * 13.7);
      _size[i] = 0.04 + 0.1 * h * h;
    }
  }

  static const count = 11;

  /// Where uRock starts among the shader's floats (after uTouch).
  static const firstUniform = CelestialShaderPainter.firstOwnUniform;

  static double _hash(double n) {
    final v = math.sin(n * 127.1) * 43758.5453;
    return v - v.floorToDouble();
  }

  final _reach = List<double>.filled(count, 0);
  final _speed = List<double>.filled(count, 0);
  final _start = List<double>.filled(count, 0);
  final _squash = List<double>.filled(count, 0);
  final _tilt = List<double>.filled(count, 0);
  final _size = List<double>.filled(count, 0);

  /// Draws them at [t] seconds around a moon of radius [r] whose middle is at
  /// [center], each only where it is, those behind her first; a touch's
  /// [wave] pushes them out a little. [out] is how far they've come (0..1).
  /// Those that don't show, hidden behind her or off her [half], aren't drawn.
  void paint(
    Canvas canvas,
    Offset center,
    ui.FragmentShader shader,
    Paint paint, {
    required double t,
    required double r,
    required double wave,
    required double out,
    required Offset? half,
  }) {
    if (out <= 0) return;
    for (final front in const [false, true]) {
      for (var i = 0; i < count; i++) {
        final (x, y, size, z) = _at(i, t, r, wave, out);
        if (z > 0 != front) continue;
        final at = Offset(x, y), reach = size * 1.32;
        if (!front && at.distance + reach < r) continue;
        if (half != null && at.dx * half.dx + at.dy * half.dy < -reach * 1.42) {
          continue;
        }
        shader
          ..setFloat(firstUniform, x)
          ..setFloat(firstUniform + 1, y)
          ..setFloat(firstUniform + 2, size)
          ..setFloat(firstUniform + 3, z)
          ..setFloat(firstUniform + 4, i.toDouble());
        canvas.drawRect(
          Rect.fromCircle(center: center + at, radius: reach),
          paint,
        );
      }
    }
  }

  (double, double, double, double) _at(
    int i,
    double t,
    double r,
    double wave,
    double out,
  ) {
    // Thrown out, they leave her heart and curve into their orbits.
    final a = (_reach[i] * (0.12 + 0.88 * out) + 0.12 * wave) * r;
    final th = _start[i] + t * _speed[i] - 0.7 * (1 - out);
    final ox = math.cos(th) * a, oy = math.sin(th) * _squash[i] * a;
    final ct = math.cos(_tilt[i]), st = math.sin(_tilt[i]);
    final z = math.sin(th);
    return (
      ct * ox - st * oy,
      st * ox + ct * oy,
      r * _size[i] * (1 + 0.18 * z) * (out * 1.6).clamp(0.0, 1.0),
      z,
    );
  }
}
