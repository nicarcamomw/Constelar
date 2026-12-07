import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'glow_batch.dart';
import 'sky_clock.dart';

/// How Tsuki looks.
enum TsukiLook {
  /// The real Moon, from NASA's maps, and nothing else.
  realista,

  /// The real Moon keeping her Seron: a breath of blue at the rim and glints
  /// that twinkle on her night side.
  magica,
}

/// How Sunny looks.
enum SunnyLook {
  /// The Sun in visible light, made by the GPU: granulation, sunspots, limb
  /// darkening.
  visible,

  /// The real Sun in extreme ultraviolet (NASA/SDO, AIA 171 Å): golden loops
  /// of plasma along its magnetic field.
  dorado,

  /// The real Sun at AIA 304 Å: its hot chromosphere, orange and alive.
  plasma,
}

/// The GPU programs that draw Tsuki and Sunny (`shaders/*.frag`) and the
/// NASA pictures they wear (`assets/celestial/`), loaded once. If a phone
/// can't run them they stay null and the moon and the sun fall back to their
/// canvas versions.
abstract final class CelestialShaders {
  static ui.FragmentProgram? tsuki;
  static ui.FragmentProgram? sunny;
  static Future<void>? _loading;

  /// The pictures decoded so far, by asset name.
  static final Map<String, ui.Image> _images = {};
  static final Map<String, Future<void>> _decoding = {};

  /// Ticks when a body's first picture is ready, so it can redraw with it.
  static final ValueNotifier<int> ready = ValueNotifier(0);

  /// A 1×1 picture for the samplers a look doesn't use.
  static final ui.Image blank = _blank();

  static const _tsukiColor = 'assets/celestial/tsuki_color.webp';
  static const _tsukiRelief = 'assets/celestial/tsuki_relief.webp';

  /// The programs, and the pictures of the default looks.
  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final loaded = await Future.wait([
        ui.FragmentProgram.fromAsset('shaders/tsuki.frag'),
        ui.FragmentProgram.fromAsset('shaders/sunny.frag'),
        _decode(_tsukiColor),
        _decode(_tsukiRelief),
        SolarLoop.of(SunnyLook.dorado)!.prime(),
      ]);
      tsuki = loaded[0] as ui.FragmentProgram;
      sunny = loaded[1] as ui.FragmentProgram;
    } catch (_) {
      tsuki = sunny = null;
    }
  }

  static Future<void> _decode(String asset) => _decoding[asset] ??= () async {
    _images[asset] = await decodeAsset(asset);
    ready.value++;
  }();

  /// Decodes a picture from the app's assets, off the UI thread; at most
  /// [width] pixels wide when given.
  static Future<ui.Image> decodeAsset(String asset, {int? width}) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: width,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static ui.Image _blank() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawPaint(Paint()..color = const Color(0xFF000000));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1, 1);
    picture.dispose();
    return image;
  }

  /// Tsuki's color and relief, or null while they load (or if they can't).
  static (ui.Image, ui.Image)? tsukiMaps() {
    final color = _images[_tsukiColor];
    final relief = _images[_tsukiRelief];
    if (color == null || relief == null) {
      _decode(_tsukiColor).ignore();
      _decode(_tsukiRelief).ignore();
      return null;
    }
    return (color, relief);
  }
}

/// A real time-lapse of the Sun from NASA/SDO: [count] frames taken 20
/// minutes apart (about five hours of the real Sun), played forward and then
/// back so the loop never jumps, each frame blending into the next.
///
/// Frames are decoded at [width] pixels (the Sun is never shown larger than
/// about 150 points), off the UI thread, as the loop first reaches them,
/// and then kept: after one pass the loop decodes nothing more, so the
/// phone isn't decoding and uploading a picture every second.
class SolarLoop {
  SolarLoop._(this._prefix, this.count);

  /// The loop for [look], or null for the Sun made from noise.
  static SolarLoop? of(SunnyLook look) => switch (look) {
    SunnyLook.visible => null,
    SunnyLook.dorado => _dorado,
    SunnyLook.plasma => _plasma,
  };

  static final _dorado = SolarLoop._('assets/celestial/sunny_dorado_', 16);
  static final _plasma = SolarLoop._('assets/celestial/sunny_plasma_', 16);

  final String _prefix;
  final int count;

  /// How long each frame takes to become the next, in seconds.
  static const secondsPerFrame = 1.2;

  /// How wide each frame is decoded: 1 MB on the GPU, not the file's 4.
  static const width = 512;

  /// At most this many frames stay decoded: all of them.
  static const keep = 16;

  /// Decoded frames, least recently used first.
  final Map<int, ui.Image> _frames = {};
  final Set<int> _decoding = {};

  /// Whether a frame is ready to show.
  bool get ready => _frames.isNotEmpty;

  String _asset(int i) => '$_prefix${i.toString().padLeft(2, '0')}.webp';

  /// The frame at [step] of the forward-and-back path.
  int _frameAt(int step) {
    final period = 2 * count - 2;
    final k = step % period;
    return k < count ? k : period - k;
  }

  /// The first two frames.
  Future<void> prime() => Future.wait([_want(0), _want(1)]);

  Future<void> _want(int i) async {
    if (_frames.containsKey(i) || !_decoding.add(i)) return;
    try {
      final image = await CelestialShaders.decodeAsset(_asset(i), width: width);
      final first = _frames.isEmpty;
      _frames[i] = image;
      _trim(i);
      if (first) CelestialShaders.ready.value++;
    } finally {
      _decoding.remove(i);
    }
  }

  void _touch(int i) {
    final image = _frames.remove(i);
    if (image != null) _frames[i] = image;
  }

  void _trim(int spare) {
    while (_frames.length > keep) {
      final oldest = _frames.keys.firstWhere(
        (k) => k != spare,
        orElse: () => spare,
      );
      _frames.remove(oldest)?.dispose();
    }
  }

  /// The two frames to show at [t] seconds and how far the first has
  /// blended into the second; null until a frame is ready.
  (ui.Image, ui.Image, double)? at(double t) {
    final pos = t / secondsPerFrame;
    final step = pos.floor();
    final a = _frameAt(step), b = _frameAt(step + 1), c = _frameAt(step + 2);
    _want(a).ignore();
    _want(b).ignore();
    _want(c).ignore();
    // Most recently used last: the frames on screen are the last to go.
    _touch(c);
    _touch(b);
    _touch(a);
    final fa = _frames[a];
    final fb = _frames[b];
    if (fa == null) {
      if (_frames.isEmpty) return null;
      final any = _frames.values.last;
      return (any, any, 0.0);
    }
    if (fb == null) return (fa, fa, 0.0);
    final f = pos - step;
    return (fa, fb, f * f * (3 - 2 * f));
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

/// Touch (and, if it [turns], drag) for a body of [radius], when [enabled].
class CelestialGestures extends StatelessWidget {
  const CelestialGestures({
    super.key,
    required this.motion,
    required this.radius,
    required this.label,
    required this.enabled,
    this.turns = true,
    this.onTapAt,
    required this.child,
  });

  final CelestialMotion motion;
  final double radius;
  final String label;
  final bool enabled;

  /// Whether a horizontal drag spins it.
  final bool turns;

  /// A tap at a point of the box (from its top left). Returns true if it
  /// took the tap (a place on the body that opens something), and then no
  /// wave goes out.
  final bool Function(Offset local)? onTapAt;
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
        onTapUp: (d) {
          if (onTapAt?.call(d.localPosition) ?? false) return;
          tap();
        },
        onHorizontalDragUpdate: turns
            ? (d) => motion.drag(d.delta.dx, radius)
            : null,
        onHorizontalDragEnd: turns
            ? (d) => motion.release(d.velocity.pixelsPerSecond.dx, radius)
            : null,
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
/// Per frame: a few numbers into the shader, one rectangle, one atlas call.
/// [bind] gives the shader what only its body has: its pictures, and for the
/// Sun how far one frame has blended into the next.
class CelestialShaderPainter extends CustomPainter {
  CelestialShaderPainter({
    required this.shader,
    required this.style,
    required this.bind,
    required this.clock,
    required this.motion,
    required this.radius,
    required this.flow,
    required this.inflow,
  }) : super(repaint: Listenable.merge([clock, motion]));

  final ui.FragmentShader shader;
  final double style;
  final void Function(ui.FragmentShader shader, double t) bind;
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
      ..setFloat(7, math.sin(a))
      ..setFloat(8, style);
    bind(shader, t);
    canvas.drawRect(Offset.zero & size, _paint..shader = shader);
    inflow.paint(canvas, size, radius, t, boosted);
  }

  @override
  bool shouldRepaint(CelestialShaderPainter old) =>
      old.shader != shader ||
      old.style != style ||
      old.bind != bind ||
      old.radius != radius ||
      old.flow != flow ||
      old.clock != clock ||
      old.motion != motion ||
      old.inflow != inflow;
}
