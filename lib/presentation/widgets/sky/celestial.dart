import 'dart:math' as math;
import 'dart:ui' as ui;

import 'dart:typed_data';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../perf/lab.dart';
import '../ambiente/liquid_wave.dart';
import '../glass/glass_shader.dart';
import 'body_fade.dart';
import 'glow_batch.dart';
import 'sky_clock.dart';
import 'sky_parallax.dart';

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
  /// The Sun in visible light: the 304 Å time-lapse worn in the
  /// photosphere's colors, with its limb darkening.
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

  /// The programs (the glass's too), and the Moon's pictures. The Sun's
  /// are its loop's, for the Ciclo shown ([SolarLoop.prime]).
  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    // On its own: a wave without it is still a wave.
    LiquidWave.load().ignore();
    try {
      final loaded = await Future.wait([
        ui.FragmentProgram.fromAsset('shaders/tsuki.frag'),
        ui.FragmentProgram.fromAsset('shaders/sunny.frag'),
        _decode(_tsukiColor),
        _decode(_tsukiRelief),
        GlassShader.load(),
      ]);
      tsuki = loaded[0] as ui.FragmentProgram;
      sunny = loaded[1] as ui.FragmentProgram;
    } catch (_) {
      tsuki = sunny = null;
    }
  }

  static bool _warmed = false;

  /// A strip of two triangles with their own texture coordinates, as the
  /// light around a body is drawn.
  static final _warmStrip = () {
    final points = Float32List.fromList([0, 0, 8, 0, 0, 8, 8, 8]);
    return ui.Vertices.raw(
      VertexMode.triangleStrip,
      points,
      textureCoordinates: points,
    );
  }();

  /// Draws each program once, out of sight and tiny, at a quiet moment: the
  /// GPU builds a program the first time it draws with it, and doing that
  /// in the middle of a switch to Sunny would cost that frame.
  ///
  /// Each in every shape it's really drawn in: a box (the face), a path (a
  /// half of it) and a strip of triangles (the light around it, see
  /// [_Glow]). On OpenGL ES each shape is a program of its own, and one
  /// left out was built on the switch's first frames, freezing the screen
  /// for a fifth of a second.
  ///
  /// Waited for ([ui.Picture.toImage]): a picture made with toImageSync and
  /// let go at once is never drawn at all, so it warmed nothing.
  static void warm() {
    if (_warmed) return;
    for (final program in [tsuki, sunny]) {
      if (program == null) continue;
      _warmed = true;
      try {
        final shader = program.fragmentShader()
          ..setFloat(0, 8)
          ..setFloat(1, 8)
          ..setFloat(3, 3)
          ..setFloat(6, 1)
          ..setImageSampler(0, blank)
          ..setImageSampler(1, blank);
        final paint = Paint()..shader = shader;
        final recorder = ui.PictureRecorder();
        Canvas(recorder)
          ..drawRect(const Rect.fromLTWH(0, 0, 8, 8), paint)
          ..drawPath(
            Path()..addPolygon(const [
              Offset(0, 0),
              Offset(8, 0),
              Offset(8, 8),
              Offset(0, 8),
            ], true),
            paint,
          )
          ..drawVertices(_warmStrip, BlendMode.srcOver, paint);
        final picture = recorder.endRecording();
        picture
            .toImage(8, 8)
            .then((image) => image.dispose(), onError: (_) {})
            .whenComplete(() {
              picture.dispose();
              shader.dispose();
            });
      } catch (_) {
        // Only a head start: the real draw works the same without it.
      }
    }
    // Her ground too (a pass over the whole 2048 × 1024 Moon): left for
    // her first frame, it made the first switch to Tsuki freeze for a
    // fifth of a second when the app opened in Sunny.
    if (tsuki != null) tsukiMaps();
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

  /// Tsuki's color and her ground ([_groundOf]), or null while they load (or
  /// if they can't).
  static (ui.Image, ui.Image)? tsukiMaps() {
    final color = _images[_tsukiColor];
    final relief = _images[_tsukiRelief];
    if (color == null || relief == null) {
      _decode(_tsukiColor).ignore();
      _decode(_tsukiRelief).ignore();
      return null;
    }
    final ground = _ground ??= _groundOf(color, relief);
    return (color, ground);
  }

  static ui.Image? _ground;

  /// How her ground slopes, worked out once from the elevation map for the
  /// whole Moon: on every frame, each pixel of her then reads it in one look
  /// instead of eight.
  static ui.Image _groundOf(ui.Image color, ui.Image relief) {
    const size = Size(2048, 1024);
    final program = tsuki;
    if (program == null) return relief;
    final shader = program.fragmentShader()
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(11, 3)
      ..setImageSampler(0, color, filterQuality: FilterQuality.low)
      ..setImageSampler(1, relief, filterQuality: FilterQuality.low);
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(Offset.zero & size, Paint()..shader = shader);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(size.width.ceil(), size.height.ceil());
    picture.dispose();
    shader.dispose();
    return image;
  }
}

/// A real time-lapse of the Sun from NASA/SDO: [count] frames taken 20
/// minutes apart (about five hours of the real Sun), played forward and then
/// back so the loop never jumps, each frame blending into the next.
///
/// Frames are decoded at [width] pixels (the Sun is never shown larger than
/// about 150 points), off the UI thread, as the loop first reaches them,
/// and then kept while it shows: after one pass the loop decodes nothing
/// more, so the phone isn't decoding and uploading a picture every second.
/// Not shown for a while ([rest]), it keeps only the two it was at: the
/// whole loop is 16 MB, and Sunny out of sight needs none of it.
class SolarLoop {
  SolarLoop._(this._prefix, this.count);

  /// The loop for [look]: the visible Sun wears the 304 Å one in its own
  /// colors.
  static SolarLoop of(SunnyLook look) => switch (look) {
    SunnyLook.visible => _plasma,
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

  /// How long it goes unseen before it lets go of its frames.
  static const rest = Duration(seconds: 45);

  final _unseen = Stopwatch()..start();

  /// Whichever loop hasn't been seen for [rest] lets go of all but two of
  /// its frames. Asked as a body is drawn: whatever shows then, Tsuki or
  /// another of Sunny's looks, isn't it.
  static void restUnseen() {
    for (final loop in [_dorado, _plasma]) {
      final frames = loop._frames;
      if (frames.length <= 2 || loop._unseen.elapsed < rest) continue;
      while (frames.length > 2) {
        frames.remove(frames.keys.first)?.dispose();
      }
    }
  }

  /// How many frames it holds now.
  int get held => _frames.length;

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
    _unseen.reset();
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
/// itself, a drag turns it under the finger (and lets it coast to a stop),
/// and a tap sends a wave of light out of where it was touched.
class CelestialMotion extends ChangeNotifier {
  CelestialMotion(this.clock, {required this.speed, this.pace})
    : _last = clock.t,
      _now = clock.t {
    (pace ?? clock).addListener(_tick);
  }

  final SkyClock clock;

  /// For a body that turns by itself: it moves on at each of its ticks, as
  /// smooth as under a finger. Without it, at the clock's.
  final SkyPace? pace;

  /// Radians a second it turns by itself.
  final double speed;

  /// How long a touch's wave takes to leave, in seconds.
  static const waveSeconds = 1.4;

  double _spin = 0;
  double _velocity = 0;
  double _last;

  /// The sky's time at the frame being drawn: the clock's own, or, while
  /// it coasts or a wave travels, carried forward to every frame between.
  double _now;
  int? _frameId;
  double? _touchedAt;
  Offset _origin = Offset.zero;
  int _touches = 0;

  /// How far it has turned, in radians.
  double get angle => faceNow * speed + _spin;

  /// The time its face is at: [now], less what it held still for while a
  /// list moved (see [CelestialShaderPainter.paint]). It goes on turning
  /// from where it was left, never leaping to where it would have been.
  double get faceNow => _now - _held;
  double _held = 0;

  /// How far a finger has turned it, apart from its own turning: changes
  /// only under a drag or as it coasts after one.
  double get spin => _spin;

  /// The time to draw it at (see [_now]).
  double get now => _now;

  /// Where the last touch landed, in radii from the center (on the body:
  /// a touch beyond its edge counts from the edge).
  Offset get origin => _origin;

  /// How many touches so far: each one's sparks fly their own way.
  int get touches => _touches;

  /// 0 when calm; 0..1 while a touch's wave travels out.
  double get pulse {
    final at = _touchedAt;
    if (at == null) return 0;
    final k = (_now - at) / waveSeconds;
    return k >= 1 ? 0 : k.clamp(0.0001, 1.0);
  }

  /// What the wave adds to the glow: strong at first, gone at the end.
  double get wave {
    final p = pulse;
    return p == 0 ? 0 : math.pow(1 - p, 1.6).toDouble();
  }

  void _tick() {
    _advance(pace?.t ?? clock.t);
    if (pace != null) notifyListeners();
  }

  void _advance(double t) {
    if (t < _now) return;
    final dt = (t - _last).clamp(0.0, 0.1);
    if (SkyParallax.scrolling && !_lively) _held += t - _now;
    _last = t;
    _now = t;
    if (_velocity == 0) return;
    _spin += _velocity * dt;
    _velocity *= math.exp(-dt * 1.6);
    if (_velocity.abs() < 0.01) _velocity = 0;
  }

  /// Coasting after a drag, or a touch's wave on its way out.
  bool get _lively => _velocity != 0 || pulse > 0;

  // The sky's clock beats 30 times a second, enough for a body that holds
  // still; a drag redraws on every move of the finger. What
  // comes after a drag (the spin running down) or after a tap (the wave)
  // would drop back to the clock's beat and look stuck, so while either
  // lasts the body is redrawn on every frame the screen shows, and then
  // goes back to resting on the clock.
  void _keepLively() {
    if (_frameId != null || !_lively || !clock.running) return;
    _frameId = SchedulerBinding.instance.scheduleFrameCallback(_frame);
  }

  void _frame(Duration stamp) {
    _frameId = null;
    if (!clock.running) return;
    _advance(clock.tAt(stamp));
    notifyListeners();
    _keepLively();
  }

  /// A tap at [at] (radii from the center; the middle if not given).
  /// Nothing with reduced motion (a wave that can't travel would only
  /// freeze as a flash).
  void touch([Offset at = Offset.zero]) {
    if (clock.still) return;
    final d = at.distance;
    _origin = d > 1 ? at / d : at;
    _touchedAt = _now;
    _touches++;
    notifyListeners();
    _keepLively();
  }

  /// A finger comes down on it: whatever it was coasting stops under the
  /// finger at once, as a spinning globe stops under a hand.
  void hold() {
    if (_velocity == 0) return;
    _velocity = 0;
    notifyListeners();
  }

  /// A drag that turns it by [radians].
  void drag(double radians) {
    _spin += radians;
    _velocity = 0;
    notifyListeners();
  }

  /// Let go turning at [radiansPerSecond]: it coasts on, slowing as a heavy
  /// sphere does. A finger that stopped before lifting leaves it still.
  void release(double radiansPerSecond) {
    if (clock.still) return;
    final v = radiansPerSecond.clamp(-6.0, 6.0);
    if (v.abs() < 0.05) return;
    _velocity = v;
    // From this very frame on: no wait for the sky's next beat.
    _last = _now;
    _keepLively();
  }

  @override
  void dispose() {
    final id = _frameId;
    if (id != null) SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    (pace ?? clock).removeListener(_tick);
    super.dispose();
  }
}

/// Touch and drag for a body of [radius], when [enabled]: a horizontal drag
/// turns it on its axis, its face sliding along with the finger. Its child is the body's box, the body at its center.
class CelestialGestures extends StatefulWidget {
  const CelestialGestures({
    super.key,
    required this.motion,
    required this.radius,
    required this.label,
    required this.enabled,
    this.onTapAt,
    required this.child,
  });

  final CelestialMotion motion;
  final double radius;
  final String label;
  final bool enabled;

  /// A tap at a point of the box (from its top left). Returns true if it
  /// took the tap (a place on the body that opens something), and then no
  /// wave goes out.
  final bool Function(Offset local)? onTapAt;
  final Widget child;

  @override
  State<CelestialGestures> createState() => _CelestialGesturesState();
}

class _CelestialGesturesState extends State<CelestialGestures> {
  /// [local] from the body's center.
  Offset _fromCenter(Offset local) =>
      local - (context.size ?? Size.zero).center(Offset.zero);

  // Turning by a positive angle carries the face left, so the finger's way is
  // the negative one.
  double _turn(Offset delta) => -delta.dx / widget.radius;

  void _tap(Offset at) {
    HapticFeedback.mediumImpact();
    widget.motion.touch(at);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Semantics(
      button: true,
      label: widget.label,
      onTap: () => _tap(Offset.zero),
      child: GestureDetector(
        // Said once, by the one over it.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.translucent,
        onTapUp: (d) {
          if (widget.onTapAt?.call(d.localPosition) ?? false) return;
          _tap(_fromCenter(d.localPosition) / widget.radius);
        },
        // The turn follows the finger from where it came down, not from
        // where the drag was recognized: no jump once it's a drag.
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragDown: (_) => widget.motion.hold(),
        onHorizontalDragUpdate: (d) => widget.motion.drag(_turn(d.delta)),
        onHorizontalDragEnd: (d) =>
            widget.motion.release(_turn(d.velocity.pixelsPerSecond)),
        child: widget.child,
      ),
    );
  }
}

/// The sparks a touch throws off: they burst out of where it landed, away
/// from the body, slowing as they go and burning out. One atlas call, and
/// only while a wave is out.
class Burst {
  Burst({required List<Color> colors, this.count = 30})
    : _rgb = colors.map(rgbOf).toList(),
      _batch = GlowBatch(count);

  final int count;
  final List<int> _rgb;
  final GlowBatch _batch;
  final _angle = <double>[], _speed = <double>[], _size = <double>[];
  final _color = <int>[];
  int? _seed;

  void _shuffle(int seed, Offset origin) {
    _seed = seed;
    final rnd = math.Random(seed * 7919 + 13);
    final d = origin.distance;
    // From the middle they fly every way; from near the edge, outward.
    final base = d < 0.12 ? 0.0 : math.atan2(origin.dy, origin.dx);
    final spread = d < 0.12 ? math.pi : math.pi * (1 - 0.55 * d.clamp(0, 1));
    _angle.clear();
    _speed.clear();
    _size.clear();
    _color.clear();
    for (var i = 0; i < count; i++) {
      _angle.add(base + (rnd.nextDouble() * 2 - 1) * spread);
      _speed.add(0.35 + rnd.nextDouble() * rnd.nextDouble() * 1.5);
      _size.add(1.2 + rnd.nextDouble() * 2.6);
      _color.add(_rgb[rnd.nextInt(_rgb.length)]);
    }
  }

  void paint(
    Canvas canvas,
    Size size,
    double radius,
    CelestialMotion motion, {
    double opacity = 1,
  }) {
    final p = motion.pulse;
    if (p == 0) return;
    if (_seed != motion.touches) _shuffle(motion.touches, motion.origin);
    final c = size.center(Offset.zero) + motion.origin * radius;
    // Fast at first, then they hang and fade.
    final out = 1 - math.pow(1 - p, 3).toDouble();
    final life = math.pow(1 - p, 1.3).toDouble();
    for (var i = 0; i < count; i++) {
      final dist = radius * _speed[i] * out;
      final a = _angle[i] + 0.25 * p * (i.isEven ? 1 : -1);
      _batch.set(
        i,
        c.dx + math.cos(a) * dist,
        c.dy + math.sin(a) * dist,
        _size[i] * (0.6 + 0.8 * life) * 3,
        _color[i],
        life * (i % 3 == 0 ? 1 : 0.7) * opacity,
      );
    }
    _batch.draw(canvas);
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
    this.reach,
    this.scale,
    this.strength,
  ) : _batch = GlowBatch(_angle.length);

  /// Where the particles start, in body radii from the center (null: the
  /// box's edge, the whole way in).
  final double? reach;

  /// How big each glow is, and how bright (0..1).
  final double scale, strength;

  /// [colors] are picked with the [weights] given (they add up to 1).
  factory Inflow({
    required int count,
    required int seed,
    required List<Color> colors,
    required List<double> weights,
    double? reach,
    double scale = 3.2,
    double strength = 1,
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
      reach,
      scale,
      strength,
    );
  }

  final List<double> _angle, _speed, _offset, _size, _spin;
  final List<int> _rgb;
  final GlowBatch _batch;

  /// Particles start at the box's edge and arrive at [radius] around [c].
  void paint(
    Canvas canvas,
    Size size,
    double radius,
    double t,
    double flow, {
    double opacity = 1,
  }) {
    final c = size.center(Offset.zero);
    final maxR = reach == null
        ? size.width / 2
        : math.min(size.width / 2, radius * reach!);
    final from = radius * 1.08;
    for (var i = 0; i < _batch.length; i++) {
      final k = (t * _speed[i] + _offset[i]) % 1.0;
      final dist = from + (maxR - from) * (1 - k);
      final a = _angle[i] + _spin[i] * k * 2;
      final alpha = math.sin(k * math.pi) * (0.35 + 0.65 * flow) * strength;
      _batch.set(
        i,
        c.dx + math.cos(a) * dist,
        c.dy + math.sin(a) * dist,
        _size[i] * (1.3 - k * 0.6) * scale,
        _rgb[i],
        alpha * opacity,
      );
    }
    _batch.draw(canvas);
  }
}

/// Which half of a body shows, each a unit vector from its middle (null for
/// all of it), so only that half is drawn: of its [face], and of the [light]
/// and the rocks around it. Read on every frame; change it at will.
class CelestialHalf {
  Offset? face, light;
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
    this.burst,
    this.extra,
    this.half,
    this.tone,
    this.pixelRatio = 1,
    this.detail = 1,
    this.fade,
    required this.pictures,
  }) : super(repaint: Listenable.merge([clock, motion, fade]));

  /// Its light and its face as last drawn: kept by whoever shows it, so a
  /// rebuild doesn't draw them again.
  final CelestialPictures pictures;

  /// The screen's pixels to each of the painter's: what the face is kept at
  /// while a list moves (see [_Face]).
  final double pixelRatio;

  /// How much of it is seen as it comes in, all of it without one.
  final BodyFade? fade;

  /// How much of its size it's seen at, 0..1: in a sky zoomed out it's drawn
  /// small, and its face and its light need no more pixels than that.
  final double detail;

  final ui.FragmentShader shader;
  final double style;
  final void Function(ui.FragmentShader shader, double t) bind;
  final SkyClock clock;
  final CelestialMotion motion;
  final double radius;
  final double flow;
  final Inflow? inflow;

  /// The sparks a touch throws off, over everything.
  final Burst? burst;

  /// What else the program draws, with the [Paint] given, under the face and
  /// then over it (`front`): the Moon's rocks.
  final void Function(
    Canvas canvas,
    Offset center,
    Paint paint,
    bool front,
    double opacity,
  )?
  extra;

  /// The half that shows, if not all of it.
  final CelestialHalf? half;

  /// What [bind] reads that changes from one build to the next (the hour's
  /// tone, an eclipse coming): while the sky moves its next beat shows it
  /// (no paint more than the sky's 30 a second); held still, it's painted
  /// at once.
  final Object? tone;

  /// Where the body's own floats start, after those every body has.
  static const firstOwnUniform = 12;

  /// While a list moves its light is drawn once, as the move starts, and
  /// kept: a beat this long never comes round mid-scroll.
  static const _movingEvery = 1e9;

  static final _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final t = motion.now, still = motion.faceNow;
    final a = motion.angle;
    pictures._keepFor(
      (style, radius, flow, half, inflow, pixelRatio, detail),
      tone,
      still: !clock.running,
    );
    final seenBy = fade?.value ?? 1.0;
    final wave = motion.wave;
    final boosted = math.min(1.0, flow + wave * 0.7);
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, still)
      ..setFloat(3, radius)
      ..setFloat(4, boosted)
      ..setFloat(5, motion.pulse)
      ..setFloat(6, math.cos(a))
      ..setFloat(7, math.sin(a))
      ..setFloat(8, style)
      ..setFloat(9, motion.origin.dx)
      ..setFloat(10, motion.origin.dy);
    bind(shader, still);
    SolarLoop.restUnseen();
    _paint.shader = shader;
    // A list moving draws the screen on every frame it has, 90 or 120 a
    // second, over a body that changes slowly (a sun turns a twentieth of
    // a radian a second). Then its light and its face are each drawn into
    // a picture once, as the move starts, and only laid while it lasts:
    // drawn again a few times a second, each of those frames came late,
    // a stutter all along the scroll. The scroll gets the GPU, and nobody
    // sees a body that turns so slowly hold still for a moment. At rest
    // they're drawn straight again: sharp to the last pixel.
    // The worlds trading places isn't one of these: there the body coming
    // in is what's looked at, and held still it arrived as a picture and
    // only then began to turn.
    final moving = clock.running && SkyParallax.scrolling;
    // Turned by a finger since the last paint, or coasting after one: then
    // it's drawn anew on every paint, a list moving or not. Spun and left
    // rolling, it keeps rolling as the page scrolls.
    final spin = motion.spin;
    final seen = pictures._spinSeen;
    final turning = seen != null && spin != seen;
    pictures._spinSeen = spin;
    shader.setFloat(11, 1);
    final lit = pictures._glow.lay(
      canvas,
      size,
      radius,
      half?.light,
      _paint,
      t: still,
      live: wave > 0 || (moving && turning),
      odd: extra != null,
      detail: _Glow.detailOf(size, detail, touched: wave > 0),
      opacity: seenBy,
      every: moving || Lab.frozen ? _movingEvery : _Glow.restEvery,
    );
    void rocks(bool front) {
      if (extra == null) return;
      // They fly on while a list moves; the rest holds still.
      shader
        ..setFloat(11, 2)
        ..setFloat(2, t);
      extra!(canvas, size.center(Offset.zero), _paint, front, seenBy);
    }

    rocks(false);
    shader
      ..setFloat(11, 0)
      ..setFloat(2, still);
    final face = _shape(size, radius + 2, half?.face);
    if (moving) {
      pictures._face.lay(
        canvas,
        face,
        _paint,
        pixelRatio,
        // The same beat all along the move: drawn on its first frame only
        // (or on each, while a touch's wave crosses it or it rolls).
        beat: 0,
        live: wave > 0 || turning,
        opacity: seenBy,
      );
    } else if (Lab.oldWay) {
      pictures._face.drop();
      canvas.drawPath(face, _paint);
    } else {
      // At rest too it's a picture, kept at the screen's own pixels (as
      // sharp as drawn straight), and drawn again a band at a time: one of
      // its [_Face.bands] on each paint, so no frame pays for the whole
      // face. Drawn straight, its program ran over every pixel of it on
      // every frame the screen drew, 120 a second, more than all the rest
      // of Inicio together. A face that turns this slowly can't be told
      // from one drawn whole each time; under a finger, or while a touch's
      // wave crosses it, it's drawn whole on every paint.
      pictures._face.layInBands(
        canvas,
        face,
        _paint,
        pixelRatio,
        spin: motion.spin,
        live: wave > 0,
        // Its light drawn on this frame, its face waits for the next: both
        // on one were the dearest frames of Inicio at rest, one in eight of
        // them late on a screen of 120.
        wait: lit,
        opacity: seenBy,
      );
    }
    rocks(true);
    // On the web a draw reads the program's numbers once the whole picture
    // is done, not as it's asked for: left on the rocks, her face was drawn
    // as one of them. (All else she draws with it goes to its own picture.)
    if (extra != null) shader.setFloat(11, 0);
    inflow?.paint(canvas, size, radius, t, boosted, opacity: seenBy);
    burst?.paint(canvas, size, radius, motion, opacity: seenBy);
  }

  /// The box around a circle of [reach] at the middle, or its half toward
  /// [side] and a little past: whoever shows it cuts it exactly.
  static Path _shape(Size size, double reach, Offset? side) {
    final c = size.center(Offset.zero);
    if (side == null) {
      return Path()..addRect(Rect.fromCircle(center: c, radius: reach));
    }
    final along = Offset(-side.dy, side.dx) * reach;
    final from = c - side * 4, far = side * (reach + 4);
    return Path()..addPolygon([
      from - along,
      from + along,
      from + along + far,
      from - along + far,
    ], true);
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
      old.inflow != inflow ||
      old.burst != burst ||
      old.half != half ||
      old.pictures != pictures ||
      old.pixelRatio != pixelRatio ||
      old.detail != detail ||
      old.fade != fade ||
      (old.tone != tone && !clock.running);
}

/// What a body has drawn of itself: its light and its face. Its State's,
/// for as long as it lives: with one in each painter, every rebuild around
/// it drew both whole again, and left the last ones to the garbage
/// collector, which can't tell how much of the GPU's memory they hold.
class CelestialPictures {
  final _glow = _Glow();
  final _face = _Face();

  /// [CelestialMotion.spin] at the last paint.
  double? _spinSeen;

  Object? _for;

  /// The tone they were drawn in.
  Object? _tone;

  /// Drawn for a body as [look] says: another look, and they start over. A
  /// new [tone] shows with the sky's next beats; held [still] there are none,
  /// and it's drawn whole at once. Setting off is no reason to: what waited
  /// drawn (the other world's body) is laid as it is.
  void _keepFor(Object look, Object? tone, {required bool still}) {
    final same = look == _for && (!still || tone == _tone);
    _tone = tone;
    if (same) return;
    _for = look;
    _glow.drop();
    _face.drop();
  }

  /// How many times a band of the face has been drawn (for tests).
  @visibleForTesting
  int get bandsDrawn => _face._drawn;

  /// The light as it's laid now (for tests).
  @visibleForTesting
  ui.Shader? get light => _glow._laid.shader;

  void dispose() {
    _glow.drop();
    _face.drop();
    _for = null;
  }
}

/// A body's face, drawn once into a picture at the screen's own pixels and
/// then only laid down: for while a list moves (see
/// [CelestialShaderPainter.paint]). A new one on each paint, which comes
/// with each beat of the sky.
class _Face {
  ui.Image? _image;
  int? _beat;
  Rect? _bounds;
  final _laid = Paint()..filterQuality = FilterQuality.low;

  /// Lays the face as it is at [beat], drawn anew only when the beat has
  /// moved on (or [live], always).
  void lay(
    Canvas canvas,
    Path shape,
    Paint paint,
    double pixelRatio, {
    required int beat,
    required bool live,
    double opacity = 1,
  }) {
    _laid.color = Color.fromRGBO(0, 0, 0, opacity);
    _dropBands();
    final bounds = shape.getBounds();
    final w = (bounds.width * pixelRatio).ceil();
    final h = (bounds.height * pixelRatio).ceil();
    var image = _image;
    if (image == null || live || beat != _beat || bounds != _bounds) {
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..scale(pixelRatio)
        ..translate(-bounds.left, -bounds.top)
        ..drawPath(shape, paint);
      final picture = recorder.endRecording();
      drop();
      image = _image = picture.toImageSync(w, h);
      picture.dispose();
      _beat = beat;
      _bounds = bounds;
    }
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Rect.fromLTWH(bounds.left, bounds.top, w / pixelRatio, h / pixelRatio),
      _laid,
    );
  }

  void drop() {
    _image?.dispose();
    _image = null;
    _beat = null;
    _dropBands();
  }

  /// At rest, how many bands the face is drawn in, top to bottom: one is
  /// drawn again on each paint.
  static const bands = 2;

  /// How many rows a band goes on under the next.
  static const _under = 2;

  final _band = List<ui.Image?>.filled(bands, null);
  var _nextBand = 0;
  var _drawn = 0;
  Rect? _bandsFor;
  double? _bandsSpin;

  /// Lays the face, each of its [bands] as last drawn, after drawing one
  /// of them again: all of them if it has none yet, has moved or grown,
  /// has been turned by a finger since ([spin]), or is [live]. None of
  /// them if it can [wait]: another picture is being drawn on this frame.
  void layInBands(
    Canvas canvas,
    Path shape,
    Paint paint,
    double pixelRatio, {
    required double spin,
    required bool live,
    bool wait = false,
    double opacity = 1,
  }) {
    _laid.color = Color.fromRGBO(0, 0, 0, opacity);
    if (_image != null) {
      _image!.dispose();
      _image = null;
      _beat = null;
    }
    final bounds = shape.getBounds();
    final w = (bounds.width * pixelRatio).ceil();
    final h = (bounds.height * pixelRatio).ceil();
    // Rows of the picture each band covers: whole pixels.
    int top(int i) => h * i ~/ bands;
    // Each goes on a little under the next one. Meeting exactly, but between
    // two pixels of the screen (a body rarely sits on a whole one), both
    // edges came out half see-through: a dark line across its middle.
    int bottom(int i) => math.min(top(i + 1) + _under, h);
    void draw(int i) {
      _drawn++;
      final rows = bottom(i) - top(i);
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..scale(pixelRatio)
        ..translate(-bounds.left, -bounds.top - top(i) / pixelRatio)
        ..drawPath(shape, paint);
      final picture = recorder.endRecording();
      _band[i]?.dispose();
      _band[i] = picture.toImageSync(w, math.max(rows, 1));
      picture.dispose();
    }

    final whole =
        live ||
        bounds != _bandsFor ||
        spin != _bandsSpin ||
        _band.any((b) => b == null);
    if (whole) {
      for (var i = 0; i < bands; i++) {
        draw(i);
      }
      _bandsFor = bounds;
      _bandsSpin = spin;
    } else if (!Lab.frozen && !wait) {
      draw(_nextBand);
      _nextBand = (_nextBand + 1) % bands;
    }
    for (var i = 0; i < bands; i++) {
      // Partly seen, the rows two bands share would show twice, a line
      // across it: each stops where the next begins.
      final end = opacity < 1 ? top(i + 1) : bottom(i);
      final rows = (end - top(i)).toDouble();
      canvas.drawImageRect(
        _band[i]!,
        Rect.fromLTWH(0, 0, w.toDouble(), rows),
        Rect.fromLTWH(
          bounds.left,
          bounds.top + top(i) / pixelRatio,
          w / pixelRatio,
          rows / pixelRatio,
        ),
        _laid,
      );
    }
  }

  void _dropBands() {
    for (var i = 0; i < bands; i++) {
      _band[i]?.dispose();
      _band[i] = null;
    }
    _bandsFor = null;
  }
}

/// The light around a body (corona, aura, a touch's rings), kept as a
/// picture: it's soft and slow, so it needs few pixels and a few frames a
/// second. The body itself is drawn straight on the screen, sharp,
/// on every frame it turns.
class _Glow {
  ui.Image? _image;
  int? _at;

  /// How often, in seconds, it's drawn anew at rest: every other beat of the
  /// sky. Its light drifts too slowly to tell, and each time is a pass of
  /// its own for the GPU.
  static const restEvery = 1 / 15;

  /// How much of its size it's drawn at: a big body's light is so soft that
  /// half the points can't be told from all of them, for a quarter of the
  /// work on the frame that draws it, the dearest of a sky at rest. All of
  /// them for a small body, and while a touch's thin rings cross it.
  static double detailOf(Size size, double detail, {required bool touched}) =>
      touched || size.width < 200 ? detail : detail * 0.5;

  final _laid = Paint();
  ui.Vertices? _ring;
  (Size, double, Offset?)? _ringFor;

  /// Lays it on [canvas] around a body of [radius] as it is at [t], drawn
  /// again with [paint] if what it has is old; [live], always. Only the half
  /// toward [side], if given. Two bodies on one screen don't draw theirs
  /// again on the same frame: one does on the [odd] ones. True if it was
  /// drawn again.
  bool lay(
    Canvas canvas,
    Size size,
    double radius,
    Offset? side,
    Paint paint, {
    required double t,
    required bool live,
    required bool odd,
    double detail = 1,
    double every = restEvery,
    double opacity = 1,
  }) {
    final beat = (t / every + (odd ? 0.62 : 0.12)).floor();
    if (_ringFor != (size, radius, side)) {
      drop();
      _ringFor = (size, radius, side);
      _ring = _shape(size, radius, side);
    }
    final anew = _image == null || live || beat != _at;
    if (anew) {
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..scale(detail)
        ..drawVertices(_ring!, BlendMode.srcOver, paint);
      final picture = recorder.endRecording();
      _image?.dispose();
      final image = _image = picture.toImageSync(
        (size.width * detail).ceil(),
        (size.height * detail).ceil(),
      );
      picture.dispose();
      _at = beat;
      final last = _laid.shader;
      _laid.shader = ui.ImageShader(
        image,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.diagonal3Values(1 / detail, 1 / detail, 1).storage,
        filterQuality: FilterQuality.low,
      );
      // It holds its picture too: left to the garbage collector, each one
      // of these (fifteen a second) kept its share of the GPU's memory.
      last?.dispose();
    }
    _laid.color = Color.fromRGBO(0, 0, 0, opacity);
    canvas.drawVertices(_ring!, BlendMode.srcOver, _laid);
    return anew;
  }

  /// Lets go of all it holds.
  void drop() {
    _image?.dispose();
    _image = null;
    _ring?.dispose();
    _ring = null;
    _ringFor = null;
    final last = _laid.shader;
    _laid.shader = null;
    last?.dispose();
  }

  /// A ring from just under the body's rim out to where the light ends:
  /// neither the body's own middle nor the box's corners, which hold nothing.
  static ui.Vertices _shape(Size size, double radius, Offset? side) {
    const steps = 48;
    final c = size.center(Offset.zero);
    // A half goes a little past its line.
    final whole = side == null ? 2 * math.pi : math.pi + 0.16;
    final from = side == null ? 0.0 : side.direction - whole / 2;
    final out = size.width / 2 / math.cos(whole / steps / 2);
    final points = Float32List((steps + 1) * 4);
    for (var i = 0; i <= steps; i++) {
      final way = Offset.fromDirection(from + whole * i / steps);
      final near = c + way * (radius - 5), far = c + way * out;
      points
        ..[i * 4] = near.dx
        ..[i * 4 + 1] = near.dy
        ..[i * 4 + 2] = far.dx
        ..[i * 4 + 3] = far.dy;
    }
    return ui.Vertices.raw(
      VertexMode.triangleStrip,
      points,
      textureCoordinates: points,
    );
  }
}
