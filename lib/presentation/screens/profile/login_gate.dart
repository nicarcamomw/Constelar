import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../../widgets/sky/celestial.dart';
import '../../widgets/sky/glow_batch.dart';
import '../../widgets/sky/sky_clock.dart';

/// The line that splits the login in two, Sunny above and Tsuki below,
/// rising to the right through [center] (the middle of their shared body).
/// It's also where the login opens, as a gate, onto the app.
@immutable
class Seam {
  const Seam(this.center);

  final Offset center;

  /// How much it rises for each step to the right.
  static const slope = 0.3;

  static final double _long = math.sqrt(1 + slope * slope);

  /// Out of the line, toward Sunny's side.
  static final up = Offset(-slope / _long, -1 / _long);

  /// Along the line, to the right.
  static final along = Offset(1 / _long, -slope / _long);

  double _yAt(double x) => center.dy - (x - center.dx) * slope;

  /// The point [k] of the way from the left edge (0) to the right one (1).
  Offset at(double k, Size size) =>
      Offset(k * size.width, _yAt(k * size.width));

  /// Sunny's side of the screen, or Tsuki's.
  Path side(Size size, {required bool upper}) {
    final l = at(0, size), r = at(1, size);
    final edge = upper ? math.min(0.0, r.dy) : math.max(size.height, l.dy);
    return Path()
      ..moveTo(l.dx, l.dy)
      ..lineTo(r.dx, r.dy)
      ..lineTo(size.width, edge)
      ..lineTo(0, edge)
      ..close();
  }

  /// How far up (or down) a side goes to be off the screen.
  double travel(Size size, {required bool upper}) =>
      upper ? -at(0, size).dy - 2 : size.height - at(1, size).dy + 2;

  /// The light along one side of the line, as strong as [glow] (0..1), and
  /// the line itself, as bright as [line].
  void paintLight(
    Canvas canvas,
    Size size, {
    required bool upper,
    required double glow,
    required double line,
  }) {
    final color = upper ? SunnyColors.sol : AppColors.seron;
    final l = at(0, size), r = at(1, size);
    final out = upper ? up : -up;
    if (glow > 0) {
      final reach = 26 + 70 * glow;
      // Past both ends of the line, so the band's own ends never show.
      final past = (r - l) * (reach / size.width);
      final a = l - past, b = r + past;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(b.dx + out.dx * reach, b.dy + out.dy * reach)
          ..lineTo(a.dx + out.dx * reach, a.dy + out.dy * reach)
          ..close(),
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(
            center,
            center + out * reach,
            [
              color.withValues(alpha: 0.75 * glow),
              color.withValues(alpha: 0.22 * glow),
              color.withValues(alpha: 0),
            ],
            const [0, 0.35, 1],
          ),
      );
    }
    if (line > 0) {
      canvas.drawLine(
        l,
        r,
        Paint()
          ..strokeWidth = 1.4
          ..color = Color.lerp(
            color,
            const Color(0xFFFFFFFF),
            0.55,
          )!.withValues(alpha: line),
      );
    }
  }

  @override
  bool operator ==(Object other) => other is Seam && other.center == center;

  @override
  int get hashCode => center.hashCode;
}

/// Keeps its child to one side of the [seam].
class SeamClipper extends CustomClipper<Path> {
  const SeamClipper(this.seam, {required this.upper});

  final Seam seam;
  final bool upper;

  @override
  Path getClip(Size size) => seam.side(size, upper: upper);

  @override
  bool shouldReclip(SeamClipper old) => old.seam != seam || old.upper != upper;
}

/// The line while the login is closed. It runs out to both edges as [drawn]
/// goes from 0 to 1, starting [from] so much of the width, shines brighter as [light] does, and [spark]
/// (0..1) is a light running along it, gold to blue.
class SeamPainter extends CustomPainter {
  SeamPainter(
    this.seam, {
    required this.from,
    required this.drawn,
    required this.light,
    required this.spark,
  }) : super(repaint: Listenable.merge([drawn, light, spark]));

  final Seam seam;
  final double from;
  final Animation<double> drawn;
  final Animation<double> light;
  final Animation<double> spark;

  static final _glow = GlowBatch(2);

  void _runner(
    Canvas canvas,
    Size size,
    double k,
    double strength, {
    double trail = 0.22,
  }) {
    final head = seam.at(k, size);
    final tail = seam.at(k - trail, size);
    final color = Color.lerp(SunnyColors.sol, AppColors.seron, k)!;
    canvas.drawLine(
      tail,
      head,
      Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(tail, head, [
          color.withValues(alpha: 0),
          Color.lerp(
            color,
            const Color(0xFFFFFFFF),
            0.6,
          )!.withValues(alpha: strength),
        ]),
    );
    _glow
      ..set(0, head.dx, head.dy, 34, rgbOf(color), 0.8 * strength)
      ..set(1, head.dx, head.dy, 11, 0xFFFFFF, strength)
      ..draw(canvas);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (drawn.value <= 0) return;
    final d = from + (1 - from) * drawn.value;
    canvas.save();
    if (d < 1) {
      canvas.clipRect(
        Rect.fromLTRB(
          size.width * (0.5 - d / 2),
          0,
          size.width * (0.5 + d / 2),
          size.height,
        ),
      );
    }
    for (final upper in const [true, false]) {
      seam.paintLight(
        canvas,
        size,
        upper: upper,
        glow: 0.14 + 0.5 * light.value,
        line: 0.55 + 0.45 * light.value,
      );
    }
    canvas.restore();
    if (d < 1) {
      _runner(canvas, size, 0.5 + d / 2, 1, trail: 0.2);
      _runner(canvas, size, 0.5 - d / 2, 1, trail: -0.2);
    }
    final s = spark.value;
    // It slips in at one edge and out past the other.
    if (s > 0 && s < 1) {
      _runner(
        canvas,
        size,
        s * 1.24,
        0.9 * math.sin(math.min(s * 4, 1) * 1.57),
      );
    }
  }

  @override
  bool shouldRepaint(SeamPainter old) =>
      old.seam != seam ||
      old.from != from ||
      old.drawn != drawn ||
      old.light != light ||
      old.spark != spark;
}

/// Motes the line sheds: embers rising on Sunny's side, blue dust sinking on
/// Tsuki's. More alive as [light] grows. One atlas call.
class MotesPainter extends CustomPainter {
  MotesPainter(
    this.seam,
    this.clock, {
    required this.drawn,
    required this.light,
  }) : super(repaint: clock);

  final Seam seam;
  final SkyPace clock;
  final Animation<double> drawn;
  final Animation<double> light;

  static const _count = 46;
  static final _motes = () {
    final rnd = math.Random(29);
    return List.generate(
      _count,
      (_) => (
        x: rnd.nextDouble(),
        speed: 0.07 + rnd.nextDouble() * 0.12,
        start: rnd.nextDouble(),
        reach: 22 + rnd.nextDouble() * rnd.nextDouble() * 120,
        sway: 4 + rnd.nextDouble() * 9,
        size: 1.6 + rnd.nextDouble() * 2.6,
        hot: rnd.nextDouble() < 0.35,
      ),
    );
  }();
  static final _batch = GlowBatch(_count);

  @override
  void paint(Canvas canvas, Size size) {
    final shown = ((drawn.value - 0.7) / 0.3).clamp(0.0, 1.0);
    if (shown == 0) return;
    final t = clock.t, more = light.value;
    for (var i = 0; i < _count; i++) {
      final m = _motes[i];
      final upper = i.isEven;
      final k = (t * m.speed + m.start) % 1.0;
      final p =
          seam.at(m.x, size) +
          (upper ? Seam.up : -Seam.up) * (m.reach * (1 + 0.6 * more) * k) +
          Seam.along * (m.sway * math.sin(t * 0.9 + i));
      _batch.set(
        i,
        p.dx,
        p.dy,
        m.size * (1.6 + more) * (1 - 0.4 * k),
        upper
            ? rgbOf(m.hot ? SunnyColors.corazon : SunnyColors.sol)
            : rgbOf(m.hot ? AppColors.luna : AppColors.seron),
        math.sin(k * math.pi) * (0.6 + 0.4 * more) * shown,
      );
    }
    _batch.draw(canvas);
  }

  @override
  bool shouldRepaint(MotesPainter old) =>
      old.seam != seam || old.clock != clock;
}

/// What the blow breaks off Tsuki: splinters of rock flying out of her from
/// the line down, tumbling, hot from it at first and then cold stone. Each is
/// a worn lump, round to the light and never with an edge, covered in her own
/// ground; one draw call for all.
abstract final class _Shards {
  static const _count = 46, _sides = 14;
  static final _all = () {
    final rnd = math.Random(17);
    return List.generate(_count, (_) {
      // Down from the line, more to its sides than straight.
      final way = math.pi * (0.04 + 0.92 * rnd.nextDouble());
      final a = rnd.nextDouble() * 6.28, b = rnd.nextDouble() * 6.28;
      final long = 0.1 + 0.14 * rnd.nextDouble();
      return (
        fly: Seam.along * math.cos(way) - Seam.up * math.sin(way),
        from: 0.15 + 0.75 * rnd.nextDouble(),
        far: 0.5 + 1.9 * math.pow(rnd.nextDouble(), 1.4),
        life: 0.55 + 0.45 * rnd.nextDouble(),
        size: 0.9 + 4.6 * math.pow(rnd.nextDouble(), 3.4),
        spin: (rnd.nextDouble() - 0.5) * 9,
        turn: rnd.nextDouble() * 2 * math.pi,
        grey: 0.7 + 0.3 * rnd.nextDouble(),
        // Its outline: longer one way, with a dent or two, all of it worn.
        rim: [
          for (var k = 0; k < _sides; k++)
            0.85 +
                long * math.cos(2 * (k * 2 * math.pi / _sides) + a) +
                0.09 * math.cos(3 * (k * 2 * math.pi / _sides) + b) +
                0.05 * math.cos(5 * (k * 2 * math.pi / _sides) + a + b),
        ],
        ground: Offset(
          80 + rnd.nextDouble() * 860,
          150 + rnd.nextDouble() * 200,
        ),
      );
    });
  }();

  // The middle of each, then its rim.
  static const _points = _sides + 1;
  static final _at = Float32List(_count * _points * 2);
  static final _colors = Int32List(_count * _points);
  static final _ground = () {
    final at = Float32List(_count * _points * 2);
    for (var i = 0; i < _count; i++) {
      final s = _all[i];
      for (var k = 0; k < _points; k++) {
        final p = k == 0
            ? s.ground
            : s.ground +
                  Offset.fromDirection(
                    (k - 1) * 2 * math.pi / _sides,
                    24 * s.rim[k - 1],
                  );
        at
          ..[(i * _points + k) * 2] = p.dx
          ..[(i * _points + k) * 2 + 1] = p.dy;
      }
    }
    return at;
  }();
  static final _order = Uint16List.fromList([
    for (var i = 0; i < _count; i++)
      for (var k = 0; k < _sides; k++) ...[
        i * _points,
        i * _points + 1 + k,
        i * _points + 1 + (k + 1) % _sides,
      ],
  ]);
  static Paint? _paint;

  /// The light's way, as on Tsuki: from the left and a little above.
  static const _sun = Offset(-0.95, -0.31);

  static void paint(Canvas canvas, Offset center, double radius, double t) {
    final maps = CelestialShaders.tsukiMaps();
    if (maps == null) return;
    final paint = _paint ??= Paint()
      ..shader = ui.ImageShader(
        maps.$1,
        TileMode.clamp,
        TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: FilterQuality.low,
      );
    for (var i = 0; i < _count; i++) {
      final s = _all[i];
      final first = i * _points;
      final age = t / s.life;
      if (age <= 0 || age >= 1) {
        _colors.fillRange(first, first + _points, 0);
        continue;
      }
      final out = 1 - math.pow(1 - age, 2.6).toDouble();
      final p = center + s.fly * (radius * (s.from + s.far * out));
      final a = s.turn + s.spin * out;
      final size = s.size * math.min(1, age * 14);
      final alpha = ((1 - math.pow(age, 3)) * 255).round();
      final heat = math.pow(1 - age, 5).toDouble();
      void point(int k, Offset at, double lit) {
        final light = s.grey * lit;
        int channel(double cold, double hot) =>
            ((cold + (hot - cold) * heat).clamp(0.0, 1.0) * 255).round();
        _at
          ..[(first + k) * 2] = at.dx
          ..[(first + k) * 2 + 1] = at.dy;
        _colors[first + k] =
            alpha << 24 |
            channel(light * 0.98, 0.9) << 16 |
            channel(light, 0.97) << 8 |
            channel(math.min(1, light * 1.04 + 0.03), 1);
      }

      // Its nearest point leans to the light: that's what makes it round.
      point(0, p + _sun * (size * 0.22), 0.95);
      for (var k = 0; k < _sides; k++) {
        final way = Offset.fromDirection(a + k * 2 * math.pi / _sides);
        final to = way.dx * _sun.dx + way.dy * _sun.dy;
        final lit = math.max(0.0, 0.42 + 0.58 * to);
        point(k + 1, p + way * (size * s.rim[k]), 0.08 + 0.85 * lit);
      }
    }
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      textureCoordinates: _ground,
      colors: _colors,
      indices: _order,
    );
    canvas.drawVertices(mesh, BlendMode.modulate, paint);
    mesh.dispose();
  }
}

/// Sparks thrown off the line to both sides, gold above and blue below.
abstract final class _Sparks {
  static const _count = 90;
  static final _all = () {
    final rnd = math.Random(5);
    return List.generate(
      _count,
      (_) => (
        x: rnd.nextDouble(),
        born: 0.06 + rnd.nextDouble() * 0.3,
        life: 0.3 + rnd.nextDouble() * 0.35,
        reach: 40 + rnd.nextDouble() * rnd.nextDouble() * 320,
        drift: (rnd.nextDouble() - 0.5) * 70,
        size: 1.4 + rnd.nextDouble() * 2.6,
        hot: rnd.nextDouble() < 0.4,
      ),
    );
  }();
  static final _comets = CometBatch(_count);

  /// At [t] (0..1), from the part of the line [wide] around its middle. In
  /// a [blow] they all fly at once.
  static void paint(
    Canvas canvas,
    Size size,
    Seam seam,
    double t, {
    double wide = 1,
    bool blow = false,
  }) {
    for (var i = 0; i < _count; i++) {
      final s = _all[i];
      final upper = i.isEven;
      final age = (t - (blow ? s.born * 0.15 : s.born)) / s.life;
      if (age <= 0 || age >= 1) {
        _comets.hide(i);
        continue;
      }
      // In a blow they fly out from the middle too.
      final side = blow ? (s.x - 0.5) * 260 : 0;
      Offset at(double age) {
        final out = 1 - math.pow(1 - math.max(0, age), 3).toDouble();
        return seam.at(0.5 + (s.x - 0.5) * wide, size) +
            (upper ? Seam.up : -Seam.up) * (s.reach * out) +
            Seam.along * ((s.drift + side) * out);
      }

      _comets.set(
        i,
        at(age),
        at(age - 0.09),
        s.size * 0.55,
        upper
            ? rgbOf(s.hot ? SunnyColors.corazon : SunnyColors.sol)
            : rgbOf(s.hot ? AppColors.luna : AppColors.seron),
        math.pow(1 - age, 1.4).toDouble(),
      );
    }
    _comets.draw(canvas);
  }
}

/// The flash of the two becoming one, as [blow] goes from 0 to 1: its light
/// is `shaders/junte.frag`, and sparks fly with it. On a phone that can't
/// run the program, only the sparks.
class BlowPainter extends CustomPainter {
  BlowPainter(this.seam, this.radius, this.blow, {required this.breaks})
    : super(repaint: blow);

  /// Whether this blow is the one that breaks pieces off her.
  final bool Function() breaks;

  final Seam seam;

  /// The body's.
  final double radius;
  final Animation<double> blow;

  static const duration = Duration(milliseconds: 1250);

  /// Pixels per logical pixel of the flash.
  static const _flashScale = 1.5;

  static ui.FragmentShader? _shader;
  static Future<void>? _loading;

  /// Gets the program, and draws a blow once out of sight: the GPU builds
  /// what it takes then, not in the middle of the real one.
  static Future<void> load() => _loading ??= () async {
    try {
      final program = await ui.FragmentProgram.fromAsset('shaders/junte.frag');
      final shader = program.fragmentShader();
      const box = Size(8, 8);
      _bind(shader, box.center(Offset.zero), 2, 0.2);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      _lay(canvas, box, shader, 1);
      _Shards.paint(canvas, box.center(Offset.zero), 2, 0.2);
      _Sparks.paint(
        canvas,
        box,
        Seam(box.center(Offset.zero)),
        0.2,
        blow: true,
      );
      final picture = recorder.endRecording();
      _shader = shader;
      // Waited for: made with toImageSync and let go at once, it would
      // never be drawn at all (see [CelestialShaders.warm]).
      picture
          .toImage(8, 8)
          .then((image) => image.dispose(), onError: (_) {})
          .whenComplete(picture.dispose);
    } catch (_) {
      _shader = null;
    }
  }();

  static void _bind(
    ui.FragmentShader s,
    Offset center,
    double r,
    double t, {
    Offset? along,
    double half = 0,
    double heat = 0,
    double clock = 0,
  }) => s
    ..setFloat(0, center.dx)
    ..setFloat(1, center.dy)
    ..setFloat(2, r)
    ..setFloat(3, t)
    ..setFloat(4, (along ?? Seam.along).dx)
    ..setFloat(5, (along ?? Seam.along).dy)
    ..setFloat(6, half / r)
    ..setFloat(7, heat)
    ..setFloat(8, clock);

  /// The weld while they sink into each other: a line through [center] along
  /// [along], [half] long each way, [heat] hot (0..1), at [clock] seconds.
  static void weld(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Offset along,
    required double half,
    required double heat,
    required double clock,
  }) {
    final shader = _shader;
    if (shader == null || heat <= 0) return;
    // The strip its light reaches, laid flat along the line.
    final box = Size(radius * 3.8, radius * 1.8);
    _bind(
      shader,
      box.center(Offset.zero),
      radius,
      0,
      along: const Offset(1, 0),
      half: half,
      heat: heat,
      clock: clock,
    );
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(along.direction)
      ..translate(-box.width / 2, -box.height / 2);
    _lay(canvas, box, shader, 2);
    canvas.restore();
  }

  /// Draws [shader] over [box] with [scale] pixels per logical pixel, and
  /// adds it to [canvas]. It's light and it covers a lot, at the most
  /// expensive moment of all: worked out on fewer pixels, it looks the same.
  static void _lay(
    Canvas canvas,
    Size box,
    ui.FragmentShader shader,
    double scale,
  ) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(scale)
      ..drawRect(Offset.zero & box, Paint()..shader = shader);
    final picture = recorder.endRecording();
    final light = picture.toImageSync(
      (box.width * scale).ceil(),
      (box.height * scale).ceil(),
    );
    picture.dispose();
    canvas.drawImageRect(
      light,
      Offset.zero & Size(light.width.toDouble(), light.height.toDouble()),
      Offset.zero & Size(light.width / scale, light.height / scale),
      Paint()
        ..blendMode = BlendMode.plus
        ..filterQuality = FilterQuality.low,
    );
    light.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = blow.value;
    if (t <= 0 || t >= 1) return;
    final shader = _shader;
    if (shader != null) {
      // As far up and down as its light gets.
      final reach = radius * 2.5;
      final top = math.max(0.0, seam.center.dy - reach);
      final box = Size(
        size.width,
        math.min(size.height, seam.center.dy + reach) - top,
      );
      _bind(shader, seam.center - Offset(0, top), radius, t);
      canvas
        ..save()
        ..translate(0, top);
      _lay(canvas, box, shader, _flashScale);
      canvas.restore();
    }
    if (breaks()) _Shards.paint(canvas, seam.center, radius, t);
    _Sparks.paint(canvas, size, seam, t, wide: 0.6, blow: true);
  }

  @override
  bool shouldRepaint(BlowPainter old) =>
      old.seam != seam || old.radius != radius || old.blow != blow;
}

/// The login opening, in two beats, like a lock giving way: the line flares
/// and its two sides come just apart, light pouring through the crack; then
/// they swing up and down and away, shedding sparks, and the app comes out
/// of the dark between them. [route] is the page's own animation, going
/// back from 1 to 0.
///
/// The sides are a photograph ([shot]) of the login as it was: while they
/// move, its two skies and its body aren't drawn again, and every frame is
/// left for the app behind.
class GatePainter extends CustomPainter {
  GatePainter(this.shot, this.seam, this.route) : super(repaint: route);

  final ui.Image shot;
  final Seam seam;
  final Animation<double> route;

  static const duration = Duration(milliseconds: 1450);

  /// When the sides start to swing, for the hand to feel it.
  static const swings = Duration(milliseconds: 400);

  static const _flare = Interval(0, 0.16, curve: Curves.easeOut);
  static const _crack = Interval(0.04, 0.2, curve: Curves.easeOutBack);
  static const _swing = Interval(0.27, 1, curve: Curves.easeInOutCubic);

  @override
  void paint(Canvas canvas, Size size) {
    final t = 1 - route.value;
    final flare = _flare.transform(t);
    final crack = 0.016 * _crack.transform(t);
    final swing = _swing.transform(t);
    final open = crack + (1 - crack) * swing;
    final screen = Offset.zero & size;

    // Behind: the app, still dark, and the light let out between the sides.
    // Only where they've come apart: the rest is under them.
    final rise = seam.travel(size, upper: true) * open - 2;
    final fall = seam.travel(size, upper: false) * open + 2;
    final l = seam.at(0, size), r = seam.at(1, size);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..moveTo(l.dx, l.dy + rise)
          ..lineTo(r.dx, r.dy + rise)
          ..lineTo(r.dx, r.dy + fall)
          ..lineTo(l.dx, l.dy + fall)
          ..close(),
      );
    canvas.drawRect(
      screen,
      Paint()
        ..color = AppColors.vacio.withValues(
          alpha: math.pow(1 - swing, 1.5).toDouble(),
        ),
    );
    final shine = flare * math.pow(1 - swing, 1.2).toDouble();
    if (shine > 0.01) {
      final glow = size.longestSide * (0.3 + 0.5 * swing);
      canvas.drawCircle(
        seam.center,
        glow,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            seam.center,
            glow,
            [
              SunnyColors.corazon.withValues(alpha: 0.9 * shine),
              AppColors.seron.withValues(alpha: 0.4 * shine),
              AppColors.seron.withValues(alpha: 0),
            ],
            const [0, 0.4, 1],
          ),
      );
    }

    canvas.restore();

    final picture = Rect.fromLTWH(
      0,
      0,
      shot.width.toDouble(),
      shot.height.toDouble(),
    );
    final edge = 1 - 0.6 * swing;
    for (final upper in const [true, false]) {
      canvas
        ..save()
        ..translate(0, seam.travel(size, upper: upper) * open)
        ..clipPath(seam.side(size, upper: upper))
        ..drawImageRect(
          shot,
          picture,
          screen,
          Paint()..filterQuality = FilterQuality.low,
        );
      seam.paintLight(
        canvas,
        size,
        upper: upper,
        glow: flare * edge,
        line: edge,
      );
      canvas.restore();
    }

    _Sparks.paint(canvas, size, seam, t);
  }

  @override
  bool shouldRepaint(GatePainter old) =>
      old.shot != shot || old.seam != seam || old.route != route;
}

/// A thread of light running round the edge of a glass pill, gold on one side
/// and blue on the other, with a soft bloom: both worlds at the door.
class RimPainter extends CustomPainter {
  RimPainter(this.clock) : super(repaint: clock);

  final SkyPace clock;

  /// Seconds to go round.
  static const _round = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(0.6);
    final pill = RRect.fromRectAndRadius(box, Radius.circular(box.height / 2));
    final turn = GradientRotation(clock.t / _round % 1 * 2 * math.pi);
    final gold = SunnyColors.sol, blue = AppColors.seron;
    for (final (width, alpha) in const [(9.0, 0.1), (4.0, 0.2), (1.3, 1.0)]) {
      canvas.drawRRect(
        pill,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..shader = SweepGradient(
            colors: [
              gold.withValues(alpha: alpha),
              gold.withValues(alpha: 0),
              blue.withValues(alpha: alpha),
              blue.withValues(alpha: 0),
              gold.withValues(alpha: alpha),
            ],
            stops: const [0, 0.3, 0.5, 0.8, 1],
            transform: turn,
          ).createShader(box),
      );
    }
  }

  @override
  bool shouldRepaint(RimPainter old) => old.clock != clock;
}
