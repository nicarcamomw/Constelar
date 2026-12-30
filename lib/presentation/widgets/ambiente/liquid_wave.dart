import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../domain/ambiente/ambiente.dart';
import '../../perf/lab.dart';
import 'ambient_tide.dart';

/// The wave between worlds as a liquid (`shaders/onda.frag`): plasma toward
/// Sunny, cold water toward Tsuki, the old screen bent through it. The GPU
/// works it out only in a band around the front; the rest of the old screen
/// is one plain mesh.
///
/// Where it can't run ([ready] false) the wave is the one drawn with meshes
/// alone, as it always could be.
abstract final class LiquidWave {
  static ui.FragmentShader? _shader;
  static Future<void>? _loading;

  /// Some GPUs read a picture made by the GPU itself upside down.
  static var _flipped = false;

  static bool get ready => _shader != null && !Lab.solid;

  /// The most the front runs past its circle, or lags it.
  static const waver = 34.0;

  /// How far the swell and what's ahead of it reach.
  static const _thick = 50.0, _ahead = 72.0;

  /// How long it takes from a touch: a tenth more than the wave of meshes,
  /// all of it at the start, for the drop to be seen.
  static const duration = Duration(milliseconds: 900);
  static const curve = Cubic(0.34, 0.22, 0.45, 1);

  /// How far the front has to go for the drop to be all wave.
  static const _whole = 440.0;

  static double _ease(double from, double to, double x) {
    final t = ((x - from) / (to - from)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// Touched, it's born as a drop: it swells out of the button, hangs from
  /// it by a neck, parts, and only then opens into the wave. How big it is
  /// and how far below the touch with the front at [r]; [past] is how much
  /// further than [r] it gets. One let go of from a drag is a circle by then.
  static ({double ball, double fall, double past}) dropAt(
    double r, {
    double after = 0,
  }) {
    if (after > 0 || r >= _whole) return (ball: r, fall: 0, past: 0);
    final ball = r * (0.42 + 0.58 * _ease(110, _whole, r));
    final fall = 100 * _ease(15, 130, r) * (1 - _ease(160, _whole, r));
    return (ball: ball, fall: fall, past: math.max(0, ball + fall - r));
  }

  static Future<void> load() => _loading ??= () async {
    // One program for every frame needs each draw to take its numbers as it
    // is asked for; the web reads them later.
    if (kIsWeb) return;
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/onda.frag');
      final shader = program.fragmentShader();
      _flipped = await _readsFlipped(shader);
      _shader = shader;
    } catch (_) {
      _shader = null;
    }
  }();

  /// Looks at a picture white above and black below through the program,
  /// far from the front, where it's shown as it is.
  static Future<bool> _readsFlipped(ui.FragmentShader shader) async {
    const side = 8, size = Size(8, 8);
    ui.Picture drawn(void Function(Canvas) paint) {
      final recorder = ui.PictureRecorder();
      paint(Canvas(recorder));
      return recorder.endRecording();
    }

    final half = drawn(
      (c) => c
        ..drawColor(const Color(0xFF000000), BlendMode.src)
        ..drawRect(
          const Rect.fromLTWH(0, 0, 8, 4),
          Paint()..color = const Color(0xFFFFFFFF),
        ),
    );
    final shot = half.toImageSync(side, side);
    half.dispose();
    _set(
      shader,
      size: size,
      origin: const Offset(-900, 0),
      radius: 0,
      thick: 1,
      grown: 0,
      held: 0,
      clock: 0,
      sunny: true,
      out: 60,
      flipped: false,
      ball: 0,
    );
    shader.setImageSampler(0, shot);
    final seen = drawn(
      (c) => c.drawRect(Offset.zero & size, Paint()..shader = shader),
    );
    final image = await seen.toImage(side, side);
    seen.dispose();
    final bytes = await image.toByteData();
    image.dispose();
    shader.setImageSampler(0, _nothing);
    shot.dispose();
    int at(int y) => bytes!.getUint8((y * side + 4) * 4);
    return at(1) < at(6);
  }

  static void _set(
    ui.FragmentShader shader, {
    required Size size,
    required Offset origin,
    required double radius,
    required double thick,
    required double grown,
    required double held,
    required double clock,
    required bool sunny,
    required double out,
    required bool flipped,
    required double ball,
    double fall = 0,
    double bead = -9,
    double neck = 1,
  }) => shader
    ..setFloat(0, size.width)
    ..setFloat(1, size.height)
    ..setFloat(2, origin.dx)
    ..setFloat(3, origin.dy)
    ..setFloat(4, radius)
    ..setFloat(5, thick)
    ..setFloat(6, grown)
    ..setFloat(7, held)
    ..setFloat(8, clock)
    ..setFloat(9, sunny ? 1 : 0)
    ..setFloat(10, out)
    ..setFloat(11, flipped ? 1 : 0)
    ..setFloat(12, ball)
    ..setFloat(13, fall)
    ..setFloat(14, bead)
    ..setFloat(15, neck);

  static final ui.Image _nothing = () {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFF000000), BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1, 1);
    picture.dispose();
    return image;
  }();

  /// The old screen it's seeing through.
  static ui.Image? _through;

  /// Lets go of the old screen's picture: a screenful of the GPU's memory.
  static void letGo() {
    if (_through == null) return;
    _through = null;
    _shader?.setImageSampler(0, _nothing);
  }

  // The old screen past the band: rings out from it, whose colors are the
  // shade that falls ahead of the water.
  static const _around = 96;
  static const _rings = [-1.5, 30.0, 70.0, 120.0, 190.0, 290.0, 430.0, 640.0];
  static final _ways = [
    for (var i = 0; i < _around; i++)
      Offset.fromDirection(i * 2 * math.pi / _around),
  ];
  static final _at = Float32List((_rings.length + 1) * _around * 2);
  static final _shade = Int32List(_at.length ~/ 2);
  static final _order = () {
    final order = Uint16List(_rings.length * _around * 6);
    var k = 0;
    for (var ring = 0; ring < _rings.length; ring++) {
      for (var i = 0; i < _around; i++) {
        final a = ring * _around + i, b = ring * _around + (i + 1) % _around;
        for (final p in [a, b, a + _around, b, b + _around, a + _around]) {
          order[k++] = p;
        }
      }
    }
    return order;
  }();

  static final _band = Paint()..style = PaintingStyle.stroke;

  /// The old screen ([image]; [shot] paints it) with the wave at [v] of its
  /// way, let go of at [after], and nothing within it.
  static void paint(
    Canvas canvas,
    Size size, {
    required ui.Image image,
    required Paint shot,
    required Offset origin,
    required double reach,
    required double v,
    required double after,
    required Ambiente to,
  }) {
    final shader = _shader!;
    final sunny = to == Ambiente.sunny;
    final r = reach * v, held = AmbientTide.held(v);
    final (:ball, :fall, :past) = dropAt(r, after: after);
    // From a drag let go it swells up from the still circle under the finger.
    final risen = ((v - after) * 9).clamp(0.0, 1.0);
    final thick = math.max(
      2.0,
      (12 + (_thick - 12) * math.min(1.0, ball / 170)) *
          (0.35 + 0.65 * held) *
          risen,
    );
    final grown =
        (after > 0 ? math.min(1.0, r / 250) : _ease(0, 270, ball)) *
        held *
        risen;
    final out = waver * grown + thick * 1.25 + _ahead + past;

    var k = 0, c = 0;
    void ring(double off, double far) {
      final dark = sunny
          ? 0.0
          : 0.58 * held * risen * math.exp(-math.max(off - 25, 0) / 130);
      final g = (255 * (1 - dark)).round();
      final shade = 0xFF000000 | g << 16 | g << 8 | g;
      for (final way in _ways) {
        _at[k++] = origin.dx + way.dx * far;
        _at[k++] = origin.dy + way.dy * far;
        _shade[c++] = shade;
      }
    }

    for (final off in _rings) {
      ring(out + off, r + out + off);
    }
    // Past the corners, also where its sides cut inside its points.
    ring(2000, math.max(reach, r + out + _rings.last) * 1.01 + 2);
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      textureCoordinates: _at,
      colors: _shade,
      indices: _order,
    );
    canvas.drawVertices(mesh, BlendMode.modulate, shot);
    mesh.dispose();

    if (!identical(_through, image)) {
      _through = image;
      shader.setImageSampler(0, image, filterQuality: FilterQuality.low);
    }
    _set(
      shader,
      size: size,
      origin: origin,
      radius: r,
      thick: thick,
      grown: grown,
      held: held * risen,
      clock: v * 1.1,
      sunny: sunny,
      out: out,
      flipped: _flipped,
      ball: ball,
      fall: fall,
      // Drawn back into the button once the neck gives.
      bead: after > 0 ? -60 : math.min(r * 0.4, 17) - 60 * _ease(70, 200, r),
      neck: 46 - 26 * _ease(50, 120, r),
    );
    final inner = math.max(0.0, ball - fall - waver * grown - thick * 0.8 - 2);
    final outer = r + out;
    canvas.drawCircle(
      origin,
      (inner + outer) / 2,
      _band
        ..strokeWidth = outer - inner
        ..shader = shader,
    );
  }
}
