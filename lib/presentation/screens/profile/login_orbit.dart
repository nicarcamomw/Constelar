import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../../widgets/sky/glow_batch.dart';
import 'login_gate.dart';

/// How Sunny and Tsuki become one, at one moment of it.
///
/// Two whole worlds come in from the sides in orbit around each other, seen
/// almost edge on, one passing in front of the other. The orbit opens toward
/// us as it closes in, until they're side by side and touch; and then they
/// sink into each other, still turning. Two balls that go through each other
/// meet along a straight line across both, so each shows up to that line and
/// no further: it's born as the point where they touch, grows as they sink,
/// and when they're in one place it's the line that splits the login. There
/// is no cut anywhere: the last moment of the way in is the login itself.
@immutable
class Orbit {
  const Orbit._(this._away, this._angle, this._open, this._size, this.sunk);

  /// At [u]: 0 far off, 1 one body.
  factory Orbit(double u) {
    final size = 0.46 + 0.54 * Curves.easeInOut.transform(u);
    final angle =
        -math.pi / 2 -
        _turns * (1 - const Cubic(0.36, 0.1, 0.4, 1).transform(u));
    if (u < _touch) {
      final k = u / _touch;
      final open = Curves.easeInOut.transform(((k - 0.35) / 0.65).clamp(0, 1));
      final kiss = _sizeAtTouch / 2;
      return Orbit._(
        kiss + (1.02 - kiss) * (1 - Curves.easeInOutSine.transform(k)),
        angle,
        0.3 + 0.7 * open,
        size,
        0,
      );
    }
    final k = (u - _touch) / (1 - _touch);
    return Orbit._(
      _sizeAtTouch / 2 * (1 - const Cubic(0.5, 0, 0.25, 1).transform(k)),
      angle,
      1,
      size,
      k,
    );
  }

  /// When they touch.
  static const _touch = 0.52;
  static final _sizeAtTouch = 0.46 + 0.54 * Curves.easeInOut.transform(_touch);

  /// How many radians they go round on the way.
  static const _turns = math.pi * 2.5;

  /// Half the way between them, in body widths.
  final double _away;

  /// Where Sunny is on the orbit, and how open it looks (1: face on).
  final double _angle, _open;
  final double _size;

  /// 0 until they touch, 1 once they're in one place.
  final double sunk;

  bool get touching => sunk > 0;

  /// How near one is: above 0, in front of the other.
  double near({required bool sunny}) {
    final n = math.sin(_angle) * math.sqrt(math.max(0, 1 - _open * _open));
    return sunny ? n : -n;
  }

  /// Where one is from the meeting point, for a body [body] wide.
  Offset place(double body, {required bool sunny}) =>
      toward(sunny: sunny) * (_away * body);

  /// The way to one from the meeting point. Once they touch it's one long,
  /// and the line between them runs across it.
  Offset toward({required bool sunny}) {
    final v =
        Seam.along * math.cos(_angle) - Seam.up * (_open * math.sin(_angle));
    return sunny ? v : -v;
  }

  /// How big one looks (1: the login's body). Nearer is bigger.
  double size({required bool sunny}) => _size * (1 + 0.3 * near(sunny: sunny));

  /// Half the line where they meet, for a body [body] wide.
  double meeting(double body) {
    final r = _size / 2;
    return body * math.sqrt(math.max(0, r * r - _away * _away));
  }
}

/// Keeps one of the two off the other's face, past the line where they meet;
/// before they touch, it shows whole. Its glow still reaches all around, so
/// no edge cuts through the light; once they're one, what's kept off widens
/// under the flash ([apart], 0..1) until each has its side of the sky.
class OrbitClipper extends CustomClipper<Path> {
  const OrbitClipper(
    this.center,
    this.body,
    this.orbit, {
    required this.apart,
    required this.sunny,
  });

  final Offset center;
  final double body;
  final Orbit orbit;
  final double apart;

  /// How far [apart] is enough: by then the circle holds all the light the
  /// other has (1.1 times its width from the middle).
  static const clear = 0.45;
  final bool sunny;

  @override
  Path getClip(Size size) {
    final whole = Path()..addRect(Offset.zero & size);
    if (!orbit.touching) return whole;
    final side = orbit.toward(sunny: sunny);
    final far = size.longestSide * 1.5;
    final along = Offset(-side.dy, side.dx) * far;
    final a = center - along, b = center + along;
    Path half(Offset out) => Path()..addPolygon([a, b, b + out, a + out], true);
    if (apart >= clear) return half(side * far);
    final face = body / 2 * orbit.size(sunny: !sunny);
    final kept = Rect.fromCircle(
      center: center + orbit.place(body, sunny: !sunny),
      radius: face * (1 + 3 * apart) + 0.5,
    );
    return Path.combine(
      PathOperation.difference,
      whole,
      Path.combine(
        PathOperation.intersect,
        half(side * -far),
        Path()..addOval(kept),
      ),
    );
  }

  @override
  bool shouldReclip(OrbitClipper old) =>
      old.center != center ||
      old.body != body ||
      old.orbit._away != orbit._away ||
      old.orbit._angle != orbit._angle ||
      old.apart != apart ||
      old.sunny != sunny;
}

/// The light each leaves behind on its way in: gold and blue, one atlas call.
class TrailPainter extends CustomPainter {
  TrailPainter(this.seam, this.body, this.u) : super(repaint: u);

  final Seam seam;
  final double body;
  final Animation<double> u;

  static const _count = 11;
  static final _glows = GlowBatch(_count * 2);

  @override
  void paint(Canvas canvas, Size size) {
    final now = u.value;
    if (now <= 0 || now >= 1) return;
    final left = 1 - Orbit(now).sunk;
    for (var i = 0; i < _count; i++) {
      final age = i / _count;
      final then = now - 0.004 - age * 0.15;
      final way = then > 0 ? Orbit(then) : null;
      for (final sunny in const [true, false]) {
        final at = i * 2 + (sunny ? 0 : 1);
        if (way == null) {
          _glows.set(at, 0, 0, 0, 0, 0);
          continue;
        }
        final p = seam.center + way.place(body, sunny: sunny);
        final thin = math.pow(1 - age, 1.5).toDouble();
        _glows.set(
          at,
          p.dx,
          p.dy,
          body * 0.42 * way.size(sunny: sunny) * (0.25 + 0.75 * thin),
          rgbOf(sunny ? SunnyColors.sol : AppColors.seron),
          0.34 * thin * left,
        );
      }
    }
    _glows.draw(canvas);
  }

  @override
  bool shouldRepaint(TrailPainter old) =>
      old.seam != seam || old.body != body || old.u != u;
}

/// The weld: the light where they meet (`shaders/junte.frag`), and the sparks
/// thrown off its two ends, where the surfaces go through each other.
class WeldPainter extends CustomPainter {
  WeldPainter(this.seam, this.body, this.u) : super(repaint: u);

  final Seam seam;
  final double body;
  final Animation<double> u;

  static const _count = 160;
  static final _sparks = () {
    final rnd = math.Random(11);
    return List.generate(
      _count,
      (_) => (
        born: rnd.nextDouble(),
        life: 0.06 + rnd.nextDouble() * 0.12,
        speed: 0.12 + rnd.nextDouble() * rnd.nextDouble() * 0.5,
        lean: (rnd.nextDouble() - 0.5) * 1.5,
        size: 0.6 + rnd.nextDouble() * 1.0,
      ),
    );
  }();
  static final _births = [
    for (final s in _sparks) Orbit._touch + s.born * (1 - Orbit._touch) * 0.8,
  ];
  static final _starts = [for (final born in _births) Orbit(born)];
  static final _comets = CometBatch(_count);

  @override
  void paint(Canvas canvas, Size size) {
    final now = u.value;
    final orbit = Orbit(now);
    if (!orbit.touching || now >= 1) return;
    final out = orbit.toward(sunny: true);
    BlowPainter.weld(
      canvas,
      center: seam.center,
      radius: body / 2,
      // As the shader has it: Sunny's side is up from the line.
      along: Offset(-out.dy, out.dx),
      half: orbit.meeting(body),
      heat: math.min(1, orbit.sunk * 7),
      clock: now * 2,
    );
    for (var i = 0; i < _count; i++) {
      final s = _sparks[i];
      final age = (now - _births[i]) / s.life;
      if (age <= 0 || age >= 1) {
        _comets.hide(i);
        continue;
      }
      // From the end of the line as it was then, off the way it pointed.
      final then = _starts[i];
      final way = then.toward(sunny: true);
      final end = Offset(-way.dy, way.dx) * (i.isEven ? 1.0 : -1.0);
      final fly = end + way * s.lean;
      final start = seam.center + end * then.meeting(body);
      Offset at(double age) =>
          start +
          fly *
              (s.speed *
                  body *
                  (1 - math.pow(1 - math.max(0, age), 2.2).toDouble()));
      _comets.set(
        i,
        at(age),
        at(age - 0.14),
        s.size,
        rgbOf(s.lean > 0 ? SunnyColors.sol : AppColors.seron),
        math.pow(1 - age, 1.3).toDouble(),
      );
    }
    _comets.draw(canvas);
  }

  @override
  bool shouldRepaint(WeldPainter old) =>
      old.seam != seam || old.body != body || old.u != u;
}

/// The dust each world carries: a couple of hundred fine specks in orbit around it,
/// every one on its own path, tilted its own way, the near ones quicker, as
/// gravity has it. They pass in front and behind. They aren't stuck to it:
/// when the world moves, the far ones are late, so it drags them behind like
/// a comet, and what moves fast draws its streak ([CometBatch]). Once the two
/// are one, all of it goes round that one, gold above the line, blue below.
class DustPainter extends CustomPainter {
  DustPainter(this.seam, this.body, this.time, {required super.repaint});

  final Seam seam;
  final double body;

  /// Seconds since the login began.
  final double Function() time;

  /// When the two are one, in seconds: what [Orbit] calls 1.
  static const together = 2.34;

  static const _count = 120;
  static final _specks = () {
    final rnd = math.Random(83);
    return List.generate(_count * 2, (_) {
      // Thick near the world, thin far from it.
      final far = 1.1 + 1.25 * math.pow(rnd.nextDouble(), 2.1);
      final tilt = (rnd.nextDouble() + rnd.nextDouble() - 1) * 0.75;
      return (
        far: far,
        phase: rnd.nextDouble() * 2 * math.pi,
        speed: 1.05 / math.pow(far, 1.5) * (0.85 + 0.3 * rnd.nextDouble()),
        lean: 0.3 + tilt,
        twist: Offset.fromDirection((rnd.nextDouble() - 0.5) * 0.7),
        late: 0.015 + (far - 1.1) * 0.12 + rnd.nextDouble() * 0.05,
        size: 0.45 + math.pow(rnd.nextDouble(), 4) * 1.15,
        light: 0.35 + 0.65 * rnd.nextDouble(),
      );
    });
  }();
  static final _comets = CometBatch(_count * 2);

  static Orbit _orbit(double t) => Orbit((t / together).clamp(0.0, 1.0));

  /// Where both were, every so often back from now: the specks, each late by
  /// its own time, look it up instead of working it out.
  static const _step = 0.02, _steps = 24;
  static final _places = List.filled(_steps * 2, Offset.zero);
  static final _sizes = List.filled(_steps * 2, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time();
    if (t <= 0) return;
    final now = _orbit(t);
    final r = body / 2;
    final shown = math.min(1.0, t / 0.4);
    final settled = t > together + _step * _steps;
    if (!settled) {
      for (var k = 0; k < _steps; k++) {
        final then = _orbit(t - k * _step);
        for (final sunny in const [true, false]) {
          final at = k * 2 + (sunny ? 0 : 1);
          _places[at] = then.place(body, sunny: sunny);
          _sizes[at] = then.size(sunny: sunny);
        }
      }
    }
    final faces = [
      for (final sunny in const [true, false])
        (now.place(body, sunny: sunny), r * now.size(sunny: sunny)),
    ];
    for (var i = 0; i < _count * 2; i++) {
      final s = _specks[i];
      final sunny = i.isEven;

      // Where it was [ago] seconds back, from the meeting point.
      var near = 0.0;
      Offset at(double ago) {
        var host = Offset.zero;
        var reach = s.far * r;
        if (!settled) {
          final k = math.min((s.late + ago) / _step, _steps - 1.001);
          final i = k.floor() * 2 + (sunny ? 0 : 1), part = k - k.floor();
          host = Offset.lerp(_places[i], _places[i + 2], part)!;
          reach *= _sizes[i] + (_sizes[i + 2] - _sizes[i]) * part;
        }
        final a = s.phase + s.speed * (t - ago);
        final x = math.cos(a), y = math.sin(a);
        final flat = y * s.lean;
        near = y;
        return host +
            Seam.along * ((x * s.twist.dx - flat * s.twist.dy) * reach) -
            Seam.up * ((x * s.twist.dy + flat * s.twist.dx) * reach);
      }

      final tail = at(0.085);
      final head = at(0);
      // Behind a face it doesn't show.
      var seen = 1.0;
      for (final face in const [true, false]) {
        if (face != sunny && !now.touching) continue;
        final (middle, wide) = faces[face ? 0 : 1];
        final gap = (head - middle).distance - wide;
        if (gap >= 2) continue;
        // In front of it, faint: the face is what's to be seen.
        seen = math.min(seen, near < 0 ? math.max(0, gap / 2) : 0.45);
      }
      if (seen <= 0) {
        _comets.hide(i);
        continue;
      }
      // Out of the line, toward Sunny's side.
      final up = head.dx * Seam.up.dx + head.dy * Seam.up.dy;
      final gold = now.sunk < 1 ? sunny : up > 0;
      final twinkle = 0.75 + 0.25 * math.sin(t * 2.3 + s.phase * 5);
      final deep = 0.8 + 0.2 * near;
      _comets.set(
        i,
        seam.center + head,
        seam.center + tail,
        s.size * deep,
        gold
            ? rgbOf(i % 6 < 2 ? SunnyColors.corazon : SunnyColors.sol)
            : rgbOf(i % 6 < 2 ? AppColors.luna : AppColors.seron),
        s.light * twinkle * deep * seen * shown,
      );
    }
    _comets.draw(canvas);
  }

  @override
  bool shouldRepaint(DustPainter old) => old.seam != seam || old.body != body;
}
