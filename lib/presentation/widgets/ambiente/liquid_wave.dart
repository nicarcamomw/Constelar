import 'dart:async';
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
/// works it out only in a band that follows the front in and out, no wider
/// than what shows; the rest of the old screen is one plain mesh.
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

  /// How far the swell reaches, and what's ahead of it: the water's ripples,
  /// or the last of the flames.
  static const _thick = 50.0, _ripples = 42.0, _flames = 26.0;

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
      final shader = program.fragmentShader()
        ..setImageSampler(1, await _grain(), filterQuality: FilterQuality.low);
      _flipped = await _readsFlipped(shader);
      _shader = shader;
    } catch (_) {
      _shader = null;
    }
  }();

  /// Chance, a square of it that goes on into itself on every side: what
  /// the flames and the swell's unevenness are read from.
  static Future<ui.Image> _grain() {
    const side = 65;
    final chance = math.Random(7);
    final bytes = Uint8List(side * side * 4);
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final at = (y * side + x) * 4;
        final from = (y % 64 * side + x % 64) * 4;
        final value = at == from ? chance.nextInt(256) : bytes[from];
        bytes.fillRange(at, at + 3, value);
        bytes[at + 3] = 255;
      }
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      bytes,
      side,
      side,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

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
    ..setFloat(4, thick)
    ..setFloat(5, grown)
    ..setFloat(6, held)
    ..setFloat(7, clock)
    ..setFloat(8, sunny ? 1 : 0)
    ..setFloat(9, out)
    ..setFloat(10, flipped ? 1 : 0)
    ..setFloat(11, ball)
    ..setFloat(12, fall)
    ..setFloat(13, bead)
    ..setFloat(14, neck);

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

  // The band itself: a ring from just within the lip to where the mesh
  // begins, both along the front as it wavers. As a circle wide enough for
  // all of it, nearly half of what the GPU worked out showed nothing.
  static final _bandAt = Float32List(_around * 4);
  static final _bandOrder = Uint16List.sublistView(_order, 0, _around * 6);
  static final _band = Paint();

  /// How far the front runs past its circle each way: the shader's `waver`,
  /// at the mesh's points.
  static final _front = Float64List(_around);
  static void _waver(double ball, double grown, double clock, bool sunny) {
    final wide = 0.8 + ball * 0.003;
    final reach = sunny ? _plasma : _water;
    for (var i = 0; i < _around; i++) {
      final way = _ways[i];
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        final (x, y, often, from, turning) = _swells[k];
        sum +=
            reach[k] *
            math.sin(
              (way.dx * x + way.dy * y) * often * wide + from + clock * turning,
            );
      }
      _front[i] = sum * grown;
    }
  }

  static const _water = [16.0, 9.0, 5.5, 3.0], _plasma = [12.0, 9.5, 7.5, 5.0];
  static const _swells = [
    (0.82, 0.57, 2.1, 0.6, 2.6),
    (-0.64, 0.77, 3.7, 2.4, -3.4),
    (0.97, -0.24, 6.1, 4.1, 4.6),
    (0.31, 0.95, 9.7, 1.3, -6.2),
  ];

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
    final (:ball, :fall, past: _) = dropAt(r, after: after);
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
    final out = thick * 1.25 + (sunny ? _flames : _ripples);
    final clock = v * 1.1;
    // Drawn back into the button once the neck gives.
    final bead = after > 0
        ? -60.0
        : math.min(r * 0.4, 17) - 60 * _ease(70, 200, r);
    final neck = 46 - 26 * _ease(50, 120, r);
    _waver(ball, grown, clock, sunny);
    final middle = origin + Offset(0, fall);

    /// How far from the [middle] the way [i] is [off] past the front, what
    /// still hangs from the button with it.
    double frontAt(int i, double off) {
      final far = ball + _front[i] + off;
      final round = bead + off;
      if (bead <= -neck || round <= 0) return far;
      final along = -_ways[i].dy * fall, across = _ways[i].dx * fall;
      final left = round * round - across * across;
      return left <= 0 ? far : math.max(far, along + math.sqrt(left));
    }

    var k = 0, c = 0;
    void ring(double Function(int) far, double off) {
      final dark = sunny
          ? 0.0
          : 0.58 * held * risen * math.exp(-math.max(off - 25, 0) / 130);
      final g = (255 * (1 - dark)).round();
      final shade = 0xFF000000 | g << 16 | g << 8 | g;
      for (var i = 0; i < _around; i++) {
        final way = _ways[i], at = far(i);
        _at[k++] = middle.dx + way.dx * at;
        _at[k++] = middle.dy + way.dy * at;
        _shade[c++] = shade;
      }
    }

    for (final off in _rings) {
      ring((i) => frontAt(i, out + off), out + off);
    }
    // Past the corners, also where its sides cut inside its points.
    final corners = math.max(
      reach + fall,
      r + fall + waver + out + _rings.last,
    );
    ring((_) => corners * 1.01 + 2, 2000);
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
      thick: thick,
      grown: grown,
      held: held * risen,
      clock: clock,
      sunny: sunny,
      out: out,
      flipped: _flipped,
      ball: ball,
      fall: fall,
      bead: bead,
      neck: neck,
    );
    for (var i = 0; i < _around; i++) {
      final way = _ways[i];
      // A slope brings the lip a little further in.
      final inner = math.max(0.0, ball + _front[i] - thick * 0.9 - 6);
      final outer = frontAt(i, out);
      _bandAt[i * 2] = middle.dx + way.dx * inner;
      _bandAt[i * 2 + 1] = middle.dy + way.dy * inner;
      _bandAt[(_around + i) * 2] = middle.dx + way.dx * outer;
      _bandAt[(_around + i) * 2 + 1] = middle.dy + way.dy * outer;
    }
    // With no colors nor places in a picture of its own, the program runs
    // straight over it.
    final band = ui.Vertices.raw(
      VertexMode.triangles,
      _bandAt,
      indices: _bandOrder,
    );
    canvas.drawVertices(band, BlendMode.srcOver, _band..shader = shader);
    band.dispose();
  }
}
