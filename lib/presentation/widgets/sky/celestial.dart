import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'glow_batch.dart';
import 'sky_clock.dart';

/// The GPU programs that draw Tsuki and Sunny (`shaders/*.frag`), loaded
/// once when the app starts. If a phone can't run them they stay null and
/// the moon and the sun fall back to their canvas versions.
abstract final class CelestialShaders {
  static ui.FragmentProgram? tsuki;
  static ui.FragmentProgram? sunny;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final loaded = await Future.wait([
        ui.FragmentProgram.fromAsset('shaders/tsuki.frag'),
        ui.FragmentProgram.fromAsset('shaders/sunny.frag'),
      ]);
      tsuki = loaded[0];
      sunny = loaded[1];
    } catch (_) {
      tsuki = sunny = null;
    }
  }
}

/// How a celestial body turns and answers a touch: it spins slowly by
/// itself, a horizontal drag turns it (and lets it coast to a stop), and a
/// tap sends a wave of light out of it.
class CelestialMotion extends ChangeNotifier {
  CelestialMotion(this.clock, {required this.speed}) : _last = clock.t {
    clock.addListener(_tick);
  }

  final SkyClock clock;

  /// Radians a second it turns by itself.
  final double speed;

  /// How long a touch's wave takes to leave, in seconds.
  static const waveSeconds = 1.4;

  double _spin = 0;
  double _velocity = 0;
  double _last;
  double? _touchedAt;

  /// How far it has turned, in radians.
  double get angle => clock.t * speed + _spin;

  /// 0 when calm; 0..1 while a touch's wave travels out.
  double get pulse {
    final at = _touchedAt;
    if (at == null) return 0;
    final k = (clock.t - at) / waveSeconds;
    return k >= 1 ? 0 : k.clamp(0.0001, 1.0);
  }

  /// What the wave adds to the glow: strong at first, gone at the end.
  double get wave {
    final p = pulse;
    return p == 0 ? 0 : math.pow(1 - p, 1.6).toDouble();
  }

  void _tick() {
    final t = clock.t;
    final dt = (t - _last).clamp(0.0, 0.1);
    _last = t;
    if (_velocity == 0) return;
    _spin += _velocity * dt;
    _velocity *= math.exp(-dt * 1.6);
    if (_velocity.abs() < 0.01) _velocity = 0;
  }

  /// A tap. Nothing with reduced motion (a wave that can't travel would
  /// only freeze as a flash).
  void touch() {
    if (clock.still) return;
    _touchedAt = clock.t;
    notifyListeners();
  }

  /// A drag of [dx] pixels across a body of [radius]: it turns that arc.
  void drag(double dx, double radius) {
    _spin += dx / radius;
    _velocity = 0;
    notifyListeners();
  }

  /// Let go at [pixelsPerSecond]: it coasts on.
  void release(double pixelsPerSecond, double radius) {
    if (clock.still) return;
    _velocity = (pixelsPerSecond / radius).clamp(-6.0, 6.0);
  }

  @override
  void dispose() {
    clock.removeListener(_tick);
    super.dispose();
  }
}

/// Touch and drag for a body of [radius], when [enabled].
class CelestialGestures extends StatelessWidget {
  const CelestialGestures({
    super.key,
    required this.motion,
    required this.radius,
    required this.label,
    required this.enabled,
    required this.child,
  });

  final CelestialMotion motion;
  final double radius;
  final String label;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    void tap() {
      HapticFeedback.lightImpact();
      motion.touch();
    }

    return Semantics(
      button: true,
      label: label,
      onTap: tap,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: tap,
        onHorizontalDragUpdate: (d) => motion.drag(d.delta.dx, radius),
        onHorizontalDragEnd: (d) =>
            motion.release(d.velocity.pixelsPerSecond.dx, radius),
        child: child,
      ),
    );
  }
}

/// Light flowing into a body in gentle spirals, drawn as one atlas call.
class Inflow {
  Inflow._(
    this._angle,
    this._speed,
    this._offset,
    this._size,
    this._spin,
    this._rgb,
  ) : _batch = GlowBatch(_angle.length);

  /// [colors] are picked with the [weights] given (they add up to 1).
  factory Inflow({
    required int count,
    required int seed,
    required List<Color> colors,
    required List<double> weights,
  }) {
    final rnd = math.Random(seed);
    final rgb = colors.map(rgbOf).toList();
    List<double> list(double Function() f) => List.generate(count, (_) => f());
    return Inflow._(
      list(() => rnd.nextDouble() * math.pi * 2),
      list(() => 0.09 + rnd.nextDouble() * 0.16),
      list(rnd.nextDouble),
      list(() => 0.9 + rnd.nextDouble() * 1.7),
      list(() => (rnd.nextDouble() - 0.5) * 1.4),
      List.generate(count, (_) {
        var h = rnd.nextDouble();
        for (var i = 0; i < weights.length; i++) {
          h -= weights[i];
          if (h <= 0) return rgb[i];
        }
        return rgb.last;
      }),
    );
  }

  final List<double> _angle, _speed, _offset, _size, _spin;
  final List<int> _rgb;
  final GlowBatch _batch;

  /// Particles start at the box's edge and arrive at [radius] around [c].
  void paint(Canvas canvas, Size size, double radius, double t, double flow) {
    final c = size.center(Offset.zero);
    final maxR = size.width / 2;
    final from = radius * 1.08;
    for (var i = 0; i < _batch.length; i++) {
      final k = (t * _speed[i] + _offset[i]) % 1.0;
      final dist = from + (maxR - from) * (1 - k);
      final a = _angle[i] + _spin[i] * k * 2;
      final alpha = math.sin(k * math.pi) * (0.35 + 0.65 * flow);
      _batch.set(
        i,
        c.dx + math.cos(a) * dist,
        c.dy + math.sin(a) * dist,
        _size[i] * (1.3 - k * 0.6) * 3.2,
        _rgb[i],
        alpha,
      );
    }
    _batch.draw(canvas);
  }
}

/// Paints a body with its GPU program, then the light flowing into it.
///
/// Per frame: eight numbers into the shader, one rectangle, one atlas call.
class CelestialShaderPainter extends CustomPainter {
  CelestialShaderPainter({
    required this.shader,
    required this.clock,
    required this.motion,
    required this.radius,
    required this.flow,
    required this.inflow,
  }) : super(repaint: Listenable.merge([clock, motion]));

  final ui.FragmentShader shader;
  final SkyClock clock;
  final CelestialMotion motion;
  final double radius;
  final double flow;
  final Inflow inflow;

  static final _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final a = motion.angle;
    final wave = motion.wave;
    final boosted = math.min(1.0, flow + wave * 0.7);
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, t)
      ..setFloat(3, radius)
      ..setFloat(4, boosted)
      ..setFloat(5, motion.pulse)
      ..setFloat(6, math.cos(a))
      ..setFloat(7, math.sin(a));
    canvas.drawRect(Offset.zero & size, _paint..shader = shader);
    inflow.paint(canvas, size, radius, t, boosted);
  }

  @override
  bool shouldRepaint(CelestialShaderPainter old) =>
      old.shader != shader ||
      old.radius != radius ||
      old.flow != flow ||
      old.clock != clock ||
      old.motion != motion ||
      old.inflow != inflow;
}
