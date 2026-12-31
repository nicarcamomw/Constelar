import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/logic/festivity.dart';
import '../../state/season_providers.dart';
import '../sky/sky_clock.dart';

/// The festivity's own weather, behind every tab and over either sky: snow
/// at Christmas, a few far fireworks on New Year's Eve, petals for Valentine's,
/// bats crossing now and then before Halloween. Nothing the rest of the
/// year, with it turned off in Ajustes, or when the phone asks for less
/// motion.
///
/// Kept sober: small, thin toward the foot of the screen where the lists
/// are, and never over them. Everything is a function of the sky's own
/// time, drawn in a single atlas call on the beat the sky already draws.
class SeasonSky extends ConsumerWidget {
  const SeasonSky({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(skyFestivityProvider);
    if (f == null || MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return SeasonWeather(
      key: ValueKey(f),
      festivity: f,
      onOver: ref.read(skyShowOverProvider.notifier).today,
    );
  }
}

/// [SeasonSky]'s drawing, for one [festivity].
class SeasonWeather extends StatefulWidget {
  const SeasonWeather({super.key, required this.festivity, this.onOver});
  final Festivity festivity;

  /// It has come to its end, if it has one ([_Weather.lasts]).
  final VoidCallback? onOver;

  @override
  State<SeasonWeather> createState() => _SeasonWeatherState();
}

class _SeasonWeatherState extends State<SeasonWeather>
    with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  late final _Weather _weather = switch (widget.festivity) {
    Festivity.christmas => _Snow(),
    Festivity.newYear => _Fireworks(),
    Festivity.valentine => _Petals(),
    Festivity.halloween => _Bats(),
  };

  @override
  void initState() {
    super.initState();
    if (_weather.lasts != null) _clock.addListener(_watch);
  }

  void _watch() {
    if (_clock.t < _weather.lasts!) return;
    _clock.removeListener(_watch);
    // Not in the middle of the frame it ticks on.
    scheduleMicrotask(() {
      if (mounted) widget.onOver?.call();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.attach(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _WeatherPainter(
              _weather,
              _clock,
              AmbientPalette.of(context).accent,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherPainter extends CustomPainter {
  _WeatherPainter(this.weather, this.clock, this.accent)
    : super(repaint: clock);

  final _Weather weather;
  final SkyClock clock;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    weather
      ..place(clock.t, size, accent)
      ..stamps.draw(canvas);
  }

  @override
  bool shouldRepaint(_WeatherPainter old) =>
      old.weather != weather || old.clock != clock || old.accent != accent;
}

/// One kind of weather: where everything is at each moment.
abstract class _Weather {
  _Stamps get stamps;

  /// Seconds until it's over; null, as long as its day.
  double? get lasts => null;

  void place(double t, Size size, Color accent);
}

/// The pictures stamped, side by side in one image.
enum _Shape { glow, streak, disc, petal, wingsUp, wingsFlat, wingsDown }

/// Small pictures turned, scaled and tinted, all in one atlas call; the
/// buffers are made once and only their numbers change.
class _Stamps {
  _Stamps(this.length, {bool additive = false})
    : _transforms = Float32List(length * 4),
      _rects = Float32List(length * 4),
      _colors = Int32List(length),
      _paint = Paint()
        ..filterQuality = FilterQuality.low
        ..blendMode = additive ? BlendMode.plus : BlendMode.srcOver {
    for (var i = 0; i < length; i++) {
      hide(i);
    }
  }

  static const _side = 64.0;

  final int length;
  final Float32List _transforms, _rects;
  final Int32List _colors;
  final Paint _paint;

  /// [shape] at ([x], [y]), [radius] to its edge, turned by [angle].
  void set(
    int i,
    _Shape shape,
    double x,
    double y,
    double radius,
    int rgb,
    double alpha, {
    double angle = 0,
  }) {
    final scale = radius * 2 / _side;
    final c = angle == 0 ? scale : math.cos(angle) * scale;
    final s = angle == 0 ? 0.0 : math.sin(angle) * scale;
    const half = _side / 2;
    final o = i * 4;
    _transforms[o] = c;
    _transforms[o + 1] = s;
    _transforms[o + 2] = x - c * half + s * half;
    _transforms[o + 3] = y - s * half - c * half;
    // A hair inside its cell: turned, no neighbour's edge comes in.
    _rects[o] = shape.index * _side + 0.5;
    _rects[o + 1] = 0.5;
    _rects[o + 2] = (shape.index + 1) * _side - 0.5;
    _rects[o + 3] = _side - 0.5;
    _colors[i] = ((alpha.clamp(0.0, 1.0) * 255).round() << 24) | rgb;
  }

  /// Unseen, but never of no size at all: a stamp scaled to nothing takes
  /// every one after it with it.
  void hide(int i) {
    _colors[i] = 0;
    _transforms[i * 4] = 1e-3;
    _transforms[i * 4 + 1] = 0;
    _rects[i * 4 + 2] = _side;
    _rects[i * 4 + 3] = _side;
  }

  void draw(Canvas canvas) => canvas.drawRawAtlas(
    _image ??= _bake(),
    _transforms,
    _rects,
    _colors,
    BlendMode.modulate,
    null,
    _paint,
  );

  static ui.Image? _image;

  static ui.Image _bake() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const c = Offset(_side / 2, _side / 2), r = _side / 2;
    final white = Paint()..color = const Color(0xFFFFFFFF);
    for (final shape in _Shape.values) {
      canvas
        ..save()
        ..translate(shape.index * _side, 0);
      switch (shape) {
        case _Shape.glow:
          canvas.drawCircle(
            c,
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                c,
                r,
                const [Color(0xFFFFFFFF), Color(0x73FFFFFF), Color(0x00FFFFFF)],
                const [0, 0.3, 1],
              ),
          );
        case _Shape.streak:
          // A spark caught by the shutter: its head at the right, the line
          // it drew behind it thinning out.
          canvas.drawPath(
            Path()
              ..moveTo(1, 32)
              ..lineTo(59, 30)
              ..quadraticBezierTo(63, 32, 59, 34)
              ..close(),
            Paint()
              ..shader = ui.Gradient.linear(
                const Offset(1, 32),
                const Offset(62, 32),
                const [Color(0x00FFFFFF), Color(0x59FFFFFF), Color(0xFFFFFFFF)],
                const [0, 0.6, 1],
              ),
          );
        case _Shape.disc:
          canvas.drawCircle(
            c,
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                c,
                r,
                const [Color(0xFFFFFFFF), Color(0xE6FFFFFF), Color(0x00FFFFFF)],
                const [0, 0.5, 1],
              ),
          );
        case _Shape.petal:
          // Broad at one end with a small notch, narrow at the other, and
          // darker toward its foot.
          canvas.drawPath(
            Path()
              ..moveTo(32, 60)
              ..cubicTo(8, 44, 8, 12, 25, 6)
              ..quadraticBezierTo(30, 6, 32, 12)
              ..quadraticBezierTo(34, 6, 39, 6)
              ..cubicTo(56, 12, 56, 44, 32, 60)
              ..close(),
            Paint()
              ..shader = ui.Gradient.linear(
                const Offset(32, 4),
                const Offset(32, 60),
                const [Color(0xFFFFFFFF), Color(0x99FFFFFF)],
              ),
          );
        case _Shape.wingsUp:
          canvas.drawPath(_bat(-13), white);
        case _Shape.wingsFlat:
          canvas.drawPath(_bat(-2), white);
        case _Shape.wingsDown:
          canvas.drawPath(_bat(10), white);
      }
      canvas.restore();
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (_side * _Shape.values.length).toInt(),
      _side.toInt(),
    );
    picture.dispose();
    return image;
  }

  /// A bat from the front, its wing tips [lift] below its shoulders (above
  /// when negative).
  static Path _bat(double lift) {
    final path = Path()
      ..addOval(const Rect.fromLTRB(28, 25, 36, 42))
      // Its ears.
      ..moveTo(28.6, 29)
      ..lineTo(28.4, 21)
      ..lineTo(32, 25.6)
      ..lineTo(35.6, 21)
      ..lineTo(35.4, 29)
      ..close();
    for (final way in const [-1.0, 1.0]) {
      double x(double d) => 32 + way * d;
      path
        ..moveTo(x(2), 27)
        ..quadraticBezierTo(x(14), 24 + lift * 0.9, x(29), 30 + lift)
        // The scallops of its wing, back to the body.
        ..quadraticBezierTo(x(24), 30 + lift * 0.7, x(21), 38 + lift * 0.5)
        ..quadraticBezierTo(x(16), 32 + lift * 0.4, x(12), 39 + lift * 0.2)
        ..quadraticBezierTo(x(7), 34, x(2), 39)
        ..close();
    }
    return path;
  }
}

/// From 1 at the top of the screen to [foot] at its foot.
double _thin(double y, double h, double foot) =>
    1 - (1 - foot) * (y / h).clamp(0.0, 1.0);

double _wrap(double v, double to) => v - to * (v / to).floorToDouble();

/// A number of its own, 0..1, for each ([a], [b]): the same every time.
double _hash(int a, int b) {
  final s = math.sin(a * 127.1 + b * 311.7) * 43758.5453;
  return s - s.floorToDouble();
}

/// Snow at three depths: mostly far and small, a few flakes near and out
/// of focus, all leaning a little on the same slow wind.
class _Snow extends _Weather {
  _Snow() : stamps = _Stamps(_far + _mid + _near);

  static const _far = 34, _mid = 18, _near = 6;

  @override
  final _Stamps stamps;

  @override
  void place(double t, Size size, Color accent) {
    final w = size.width, h = size.height;
    // The wind breathes over half a minute: never still, never a gust.
    final wind = 12 * math.sin(t / 9) + 7 * math.sin(t / 4.3 + 1);
    // As dense on a tablet as on a phone, only further apart.
    for (var i = 0; i < stamps.length; i++) {
      final a = _hash(i, 1), b = _hash(i, 2), c = _hash(i, 3);
      final near = i >= _far + _mid, far = i < _far;
      final speed = near
          ? 46 + 16 * a
          : far
          ? 13 + 9 * a
          : 25 + 12 * a;
      final radius = near
          ? 9 + 6 * c
          : far
          ? 1.6 + 0.8 * c
          : 2.7 + 1.6 * c;
      final depth = near
          ? 1.7
          : far
          ? 0.5
          : 1.0;
      final y = _wrap(b * (h + 40) + t * speed, h + 40) - 20;
      final x =
          _wrap(
            a * (w + 40) +
                wind * depth +
                (4 + 7 * c) * math.sin(t * (0.4 + 0.5 * b) + c * 6.28),
            w + 40,
          ) -
          20;
      final alpha = near
          ? 0.2
          : far
          ? 0.5
          : 0.74;
      stamps.set(
        i,
        near ? _Shape.glow : _Shape.disc,
        x,
        y,
        radius,
        0xEAF2FF,
        alpha * _thin(y, h, 0.45),
      );
    }
  }
}

/// Far fireworks, high up: one climbs, opens and falls away, and a while
/// later another somewhere else. Seven, and that's it: all day long they
/// would only be in the way. Each spark is the line it draws: long as
/// it's flung out, short as it hangs and falls.
class _Fireworks extends _Weather {
  _Fireworks() : stamps = _Stamps(_shells * (_sparks * 2 + 1), additive: true);

  static const _shells = 3, _sparks = 52;

  /// Seconds between one and the next in the same shell's turn, to climb
  /// and to fall.
  static const _every = 7.8, _climb = 0.9, _fall = 2.6;

  /// None goes up after this many seconds.
  static const _last = 14.0;

  @override
  double get lasts => _last + _climb + _fall;

  static const _colors = [
    0xFFD27A, 0xFF8E9E, 0x8FD0FF, 0xC9A8FF, 0x9FF0CF, 0xFFF1D0, //
  ];

  @override
  final _Stamps stamps;

  @override
  void place(double t, Size size, Color accent) {
    final w = size.width, h = size.height;
    var i = 0;
    for (var s = 0; s < _shells; s++) {
      // The first opens soon after the app does.
      final first = s / _shells + 0.9;
      final at = t / _every + first;
      final turn = at.floor();
      if ((turn - first) * _every > _last) {
        for (final end = i + _sparks * 2 + 1; i < end; i++) {
          stamps.hide(i);
        }
        continue;
      }
      final age = (at - turn) * _every;
      // To either side: the middle of Inicio is the moon's, or the sun's.
      final side = w * (0.05 + 0.2 * _hash(turn, s * 7 + 1));
      final x = (turn + s).isEven ? side : w - side;
      final y = h * (0.12 + 0.28 * _hash(turn, s * 7 + 2));
      final reach = math.min(w, 520) * (0.15 + 0.09 * _hash(turn, s * 7 + 3));
      final hue = _colors[(_hash(turn, s * 7 + 4) * _colors.length).floor()];
      // Two colours in some of them.
      final other = _hash(turn, s * 7 + 5) < 0.4 ? 0xFFF1D0 : hue;

      // Climbing: a faint point slowing down to where it opens.
      if (age < _climb) {
        final k = age / _climb, up = 1 - (1 - k) * (1 - k);
        stamps.set(
          i,
          _Shape.glow,
          x + 3 * math.sin(k * 9),
          y + h * 0.24 * (1 - up),
          3.4,
          0xFFE2B0,
          0.8 * math.min(1, k * 4) * (1 - k * 0.4),
        );
      } else {
        // The flash as it opens.
        final f = 1 - (age - _climb) / 0.35;
        f <= 0
            ? stamps.hide(i)
            : stamps.set(i, _Shape.glow, x, y, reach * 0.9, hue, 0.30 * f * f);
      }
      i++;
      final k = age - _climb;
      for (var p = 0; p < _sparks; p++, i += 2) {
        if (k <= 0 || k >= _fall) {
          stamps
            ..hide(i)
            ..hide(i + 1);
          continue;
        }
        // Around a sphere seen from afar: some fly toward the eye.
        final a = p * 2.399963 + turn;
        final out =
            (0.1 + 0.9 * math.sqrt((p + 0.5) / _sparks)) *
            (0.92 + 0.16 * _hash(p, 41));
        final cos = math.cos(a) * out, sin = math.sin(a) * out;
        // Flung out and braked by the air, then falling; its line goes back
        // to where it was a third of a second ago.
        final was = math.max(0.0, k - 0.34);
        final now = reach * (1 - math.exp(-3.2 * k));
        final then = reach * (1 - math.exp(-3.2 * was));
        final px = x + cos * now, py = y + sin * now + 11 * k * k;
        final dx = cos * (now - then);
        final dy = sin * (now - then) + 11 * (k * k - was * was);
        final long = math.max(5.0, math.sqrt(dx * dx + dy * dy));
        final angle = math.atan2(dy, dx);
        final life = 1 - k / _fall;
        // Near its end each spark flickers out on its own.
        final flicker = k < _fall * 0.5
            ? 1.0
            : 0.6 + 0.4 * math.sin(k * 24 + p * 1.7);
        final light = math.min(1, 1.5 * life) * flicker;
        final rgb = p.isEven ? hue : other;
        stamps
          ..set(
            i,
            _Shape.streak,
            px - math.cos(angle) * long / 2,
            py - math.sin(angle) * long / 2,
            long / 2,
            rgb,
            0.85 * light,
            angle: angle,
          )
          // Its light on the air around it.
          ..set(i + 1, _Shape.glow, px, py, 3.4, rgb, 0.5 * light);
      }
    }
  }
}

/// Petals let go somewhere above, turning as they come down.
class _Petals extends _Weather {
  _Petals() : stamps = _Stamps(_count);

  static const _count = 20;
  static const _colors = [0xFF9DB5, 0xFFB7C6, 0xF77F9F, 0xFFD3DC];

  @override
  final _Stamps stamps;

  @override
  void place(double t, Size size, Color accent) {
    final w = size.width, h = size.height;
    for (var i = 0; i < _count; i++) {
      final a = _hash(i, 11), b = _hash(i, 12), c = _hash(i, 13);
      final y = _wrap(b * (h + 60) + t * (15 + 15 * a), h + 60) - 30;
      // It rocks from side to side, and leans the way it goes.
      final rock = t * (0.55 + 0.5 * c) + a * 6.28;
      final x =
          _wrap(c * (w + 60) + t * 5 + (16 + 18 * b) * math.sin(rock), w + 60) -
          30;
      stamps.set(
        i,
        _Shape.petal,
        x,
        y,
        4.8 + 4 * a,
        _colors[i % _colors.length],
        (0.5 + 0.3 * c) * _thin(y, h, 0.4),
        angle: b * 6.28 + 0.9 * math.cos(rock) + t * 0.12,
      );
    }
  }
}

/// A few bats that cross now and then, high up, and embers rising slowly
/// from the foot of the sky.
class _Bats extends _Weather {
  _Bats() : stamps = _Stamps(_flock + _embers);

  static const _flock = 6, _embers = 16;

  /// Seconds from one crossing to the next, and what one takes.
  static const _every = 19.0, _crossing = 8.5;

  static const _beat = [
    _Shape.wingsUp,
    _Shape.wingsFlat,
    _Shape.wingsDown,
    _Shape.wingsFlat,
  ];

  @override
  final _Stamps stamps;

  @override
  void place(double t, Size size, Color accent) {
    final w = size.width, h = size.height;
    // The first ones a moment after the app opens.
    final at = t / _every + 0.93;
    final turn = at.floor();
    final age = (at - turn) * _every;
    final right = _hash(turn, 21) < 0.5;
    final base = h * (0.2 + 0.16 * _hash(turn, 22));
    // Silhouettes, in the world's own light gone dim.
    final dim = Color.lerp(accent, const Color(0xFF1A1030), 0.55)!;
    final rgb = dim.toARGB32() & 0xFFFFFF;
    for (var i = 0; i < _flock; i++) {
      final a = _hash(turn * 9 + i, 23), b = _hash(turn * 9 + i, 24);
      final k = (age - i * 0.42 - a * 0.4) / _crossing;
      if (k <= 0 || k >= 1) {
        stamps.hide(i);
        continue;
      }
      final along = -30 + (w + 60) * k;
      final x = right ? along : w - along;
      // Never a straight line: each dips and climbs on its own.
      final y =
          base +
          (b - 0.5) * h * 0.09 +
          16 * math.sin(k * 11 + a * 6.28) +
          6 * math.sin(k * 27 + b * 6.28);
      final flap = ((t * (7.5 + 2 * a) + b * 4) % 4).floor();
      stamps.set(
        i,
        _beat[flap],
        x,
        y,
        10 + 7 * b,
        rgb,
        0.85,
        angle: 0.16 * math.cos(k * 11 + a * 6.28) * (right ? 1 : -1),
      );
    }
    for (var e = 0; e < _embers; e++) {
      final a = _hash(e, 31), b = _hash(e, 32), c = _hash(e, 33);
      // Up from below, gone before the middle of the screen.
      final k = _wrap(a + t * (0.028 + 0.02 * b), 1);
      stamps.set(
        _flock + e,
        _Shape.glow,
        c * w + 14 * math.sin(t * (0.5 + 0.4 * a) + b * 6.28),
        h * (1.02 - 0.5 * k),
        2.2 + 1.8 * b,
        0xFF9440,
        0.75 *
            math.sin(math.pi * k) *
            (0.7 + 0.3 * math.sin(t * (3 + 2 * c) + a * 6.28)),
      );
    }
  }
}
