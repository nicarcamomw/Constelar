import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/entities/camino.dart';
import '../../../l10n/l10n.dart';

/// A world's way as its own constellation, drawn from its [id]: the stops
/// reached lit and joined, the last one the brightest, and those ahead
/// waiting. Still, but for the light going on to the next star.
class CaminoSky extends StatefulWidget {
  const CaminoSky({
    super.key,
    required this.id,
    required this.camino,
    required this.whole,
    required this.color,
    this.height = 120,
  });

  final String id;
  final Camino camino;

  /// The world is finished: every star lit.
  final bool whole;
  final Color color;
  final double height;

  @override
  State<CaminoSky> createState() => _CaminoSkyState();
}

/// How the light goes on to the next star, in milliseconds: it's gathered
/// where it was, flies, and lands, the star bursting alight and the whole
/// constellation answering.
abstract final class CaminoFlight {
  /// While the sheet it was told in leaves.
  static const wait = 260;
  static const leaves = wait + 240;

  /// From one star to the next; a little more for each one further.
  static int flies(double stars) =>
      640 + (110 * (stars - 1)).clamp(0, 900).round();

  /// What's left of it once it lands.
  static const settles = 1150;

  /// When it lands, going [stars] further.
  static Duration lands(int stars) =>
      Duration(milliseconds: leaves + flies(stars.toDouble()));
}

/// How a world is finished, in milliseconds: the light goes back to where
/// it all began, runs the whole way through with each star bursting as it
/// passes, and at the end they all light up at once.
abstract final class CaminoFinale {
  static const leaves = CaminoFlight.leaves;

  /// Back to the first star.
  static const returns = 460;
  static const sets = leaves + returns;

  /// Through all of them.
  static int runs(double stars) =>
      760 + (70 * (stars - 1)).clamp(0, 840).round();

  /// What a star it passes takes to go quiet, and what all of them do.
  static const bursts = 620, settles = 1700;

  /// When they all light up, the way being of [stars].
  static Duration crowns(int stars) =>
      Duration(milliseconds: sets + runs(stars.toDouble()));

  /// Slow at first: where the run is at [t], and when it gets there.
  static double ran(double t) => math.pow(t, 1.4).toDouble();
  static double when(double far) => math.pow(far, 1 / 1.4).toDouble();
}

class _CaminoSkyState extends State<CaminoSky>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, value: 1)
    ..addListener(_landing)
    ..addStatusListener(_settled);

  /// Where the light is (a star's index), and how many stars there are.
  late ({double at, double stars}) _from = _to, _goal = _to;
  bool _landed = true;

  /// It was just finished: the whole way, lit from end to end.
  bool _finale = false;
  int get _lands => _finale
      ? CaminoFinale.sets + CaminoFinale.runs(_goal.stars)
      : CaminoFlight.leaves + _flies;

  /// Going on, not back (one taken out, or undone).
  bool get _on => _goal.at > _from.at;
  int get _flies => CaminoFlight.flies(_goal.at - _from.at);
  int get _length => _finale
      ? _lands + CaminoFinale.settles
      : _on
      ? CaminoFlight.leaves + _flies + CaminoFlight.settles
      : AppMotion.slow.inMilliseconds;

  ({double at, double stars}) get _to {
    final c = widget.camino;
    final stars = widget.whole
        ? math.max(c.at, c.total ?? 0)
        // Nobody knows how many are left: a few, fading away.
        : c.total ?? math.min(c.at + 3, Camino.maxStops);
    return (
      at: (widget.whole ? stars - 1 : c.at - 1).toDouble(),
      stars: stars.toDouble(),
    );
  }

  _Light get _now {
    if (!_c.isAnimating) return _Light(at: _goal.at, stars: _goal.stars);
    final ms = _c.value * _length;
    double part(num from, num length) => ((ms - from) / length).clamp(0.0, 1.0);
    if (_finale) {
      return _Light(
        at: _goal.at,
        stars: ui.lerpDouble(
          _from.stars,
          _goal.stars,
          AppMotion.move.transform(part(CaminoFlight.wait, 420)),
        )!,
        from: _from.at,
        gathered: part(CaminoFlight.wait, 240),
        finale: (
          returned: part(CaminoFinale.leaves, CaminoFinale.returns),
          ran: part(CaminoFinale.sets, _lands - CaminoFinale.sets),
          crowned: part(_lands, CaminoFinale.settles),
        ),
        time: ms,
      );
    }
    if (!_on) {
      final t = AppMotion.move.transform(_c.value);
      return _Light(
        at: ui.lerpDouble(_from.at, _goal.at, t)!,
        stars: ui.lerpDouble(_from.stars, _goal.stars, t)!,
        back: true,
      );
    }
    final flown = part(CaminoFlight.leaves, _flies);
    return _Light(
      at: ui.lerpDouble(
        _from.at,
        _goal.at,
        // It sets off slowly, and gets there fast.
        const Cubic(0.6, 0, 0.72, 0.72).transform(flown),
      )!,
      stars: ui.lerpDouble(
        _from.stars,
        _goal.stars,
        AppMotion.move.transform(part(CaminoFlight.wait, 420)),
      )!,
      from: _from.at,
      gathered: part(CaminoFlight.wait, 240),
      flown: flown,
      landed: part(CaminoFlight.leaves + _flies, CaminoFlight.settles),
      time: ms,
    );
  }

  void _landing() {
    if (_landed || _c.value * _length < _lands) return;
    _landed = true;
    _finale ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
  }

  void _settled(AnimationStatus status) {
    // At rest it's no layer of its own again.
    if (!status.isAnimating && mounted) setState(() {});
  }

  @override
  void didUpdateWidget(CaminoSky old) {
    super.didUpdateWidget(old);
    final ends = widget.whole && !old.whole && widget.id == old.id;
    if (_to == _goal && !ends) {
      if (!widget.whole) _finale = false;
      return;
    }
    final now = _now;
    _from = (at: now.at, stars: now.stars);
    _goal = _to;
    final moves = caminoMoves(context);
    _finale = ends && moves && _goal.stars > 1;
    _landed = !moves || !_on && !_finale;
    if (!moves) {
      _c.value = 1;
    } else {
      _c
        ..duration = Duration(milliseconds: _length)
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = widget.camino;
    final sky = CustomPaint(
      size: Size(double.infinity, widget.height),
      painter: _SkyPainter(
        moving: _c,
        now: () => _now,
        goal: _goal,
        seed: caminoSeed(widget.id),
        whole: widget.whole,
        fades: c.total == null && !widget.whole,
        color: widget.color,
      ),
    );
    return Semantics(
      label: widget.whole
          ? l.caminoWhole
          : c.total == null
          ? l.caminoStops(c.at)
          : l.caminoOf(c.at, c.total!),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        // A layer of its own only while the light moves, so the card around
        // isn't drawn again; still, it's part of the card's picture.
        child: _c.isAnimating ? RepaintBoundary(child: sky) : sky,
      ),
    );
  }
}

/// Whether the light is seen going: not with reduced motion, nor on a page
/// that's out of sight.
bool caminoMoves(BuildContext context) =>
    !MediaQuery.disableAnimationsOf(context) &&
    TickerMode.getValuesNotifier(context).value.enabled;

/// The light at one moment.
class _Light {
  const _Light({
    required this.at,
    required this.stars,
    this.from = 0,
    this.gathered = 0,
    this.flown = 1,
    this.landed = 1,
    this.time = 0,
    this.back = false,
    this.finale,
  });

  final double at, stars, from;

  /// Each of its parts, from 0 to 1.
  final double gathered, flown, landed;
  final double time;
  final bool back;

  /// The world being finished: back at the first star, through them all, and
  /// all of them alight.
  final ({double returned, double ran, double crowned})? finale;

  bool get flying => flown > 0 && flown < 1;
  bool get landing => flown == 1 && landed < 1;
}

/// A small, steady number of [id]: its constellation is always the same.
int caminoSeed(String id) {
  var h = 0x811c9dc5;
  for (final c in id.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// 0..1, always the same for the star [i] of [seed].
double _chance(int seed, int i) {
  var h = (seed ^ (i * 0x9e3779b1)) & 0xffffffff;
  h = ((h ^ (h >> 15)) * 0x2c1b3c6d) & 0xffffffff;
  h = ((h ^ (h >> 12)) * 0x297a2d39) & 0xffffffff;
  return (h ^ (h >> 15)) / 0xffffffff;
}

/// Where the star [i] is, of [stars] across [size]: up and down by turns,
/// each world in its own way.
Offset caminoStar(int seed, int i, double stars, Size size) {
  const side = 16.0;
  if (stars <= 1) return Offset(size.width / 2, size.height / 2);
  final step = (size.width - side * 2) / (stars - 1);
  // Many, close together: they follow a wave, or it would be a saw.
  final loose = ((step - 8) / 20).clamp(0.12, 1.0);
  final up = (i + seed).isEven ? -1 : 1;
  final wave = math.sin((i / (stars - 1) * 2.6 + _chance(seed, -1)) * math.pi);
  final y =
      0.5 +
      up * (0.1 + 0.28 * _chance(seed, i * 2)) * loose +
      0.3 * wave * (1 - loose);
  final shift = (_chance(seed, i * 2 + 1) - 0.5) * 0.4;
  return Offset(
    (side + (i + shift) * step).clamp(side, size.width - side),
    y * size.height,
  );
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required Animation<double> moving,
    required this.now,
    required this.goal,
    required this.seed,
    required this.whole,
    required this.fades,
    required this.color,
  }) : super(repaint: moving);

  final _Light Function() now;
  final ({double at, double stars}) goal;
  final int seed;

  /// Finished: no star is where they are, all of them shine.
  final bool whole;
  final bool fades;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final light = now();
    final at = light.at, stars = light.stars;
    final count = stars.ceil();
    final points = [
      for (var i = 0; i < count; i++) caminoStar(seed, i, stars, size),
    ];
    final step = stars <= 1 ? size.width : size.width / (stars - 1);
    // Many stars: smaller, so they don't touch.
    final scale = (step / 30).clamp(0.3, 1.0);
    final last = goal.at.round().clamp(0, count - 1);

    /// Where the light is between two stars, [index] not a whole number.
    Offset along(double index) {
      final i = index.floor().clamp(0, count - 1);
      return i >= count - 1
          ? points.last
          : Offset.lerp(points[i], points[i + 1], index - i)!;
    }

    if (light.finale case final f?) {
      return _paintFinale(canvas, size, light, f, points, along, scale);
    }

    // How much of a star still to come shows.
    double shown(int i) {
      final arriving = (stars - i).clamp(0.0, 1.0);
      if (!fades) return arriving;
      return arriving * (1 - (i - at) / 4.2).clamp(0.0, 1.0);
    }

    // Landed: a wave of light goes back over all that was walked.
    final wave = light.landing
        ? ui.lerpDouble(
            goal.at + 0.6,
            -1,
            Curves.easeOut.transform((light.landed / 0.8).clamp(0.0, 1.0)),
          )!
        : null;
    final width = math.max(1.1, goal.at * 0.22);
    double answers(double i) => wave == null
        ? 0
        : math.exp(-math.pow((i - wave) / width, 2)) * (1 - light.landed);

    final glow = Paint()
      ..strokeWidth = 5 * scale
      ..strokeCap = StrokeCap.round;
    final line = Paint()
      ..strokeWidth = math.max(1, 1.5 * scale)
      ..strokeCap = StrokeCap.round;
    final dots = Paint();
    for (var i = 0; i < count - 1; i++) {
      final a = points[i], b = points[i + 1];
      final part = (at - i).clamp(0.0, 1.0);
      if (part > 0) {
        final end = Offset.lerp(a, b, part)!;
        final lit = answers(i + 0.5);
        glow.color = color.withValues(alpha: 0.16 + 0.34 * lit);
        line.color = Color.lerp(
          color,
          Colors.white,
          0.7 * lit,
        )!.withValues(alpha: 0.9);
        canvas
          ..drawLine(a, end, glow)
          ..drawLine(a, end, line);
      }
      if (part < 1) {
        dots.color = AppColors.luna.withValues(alpha: 0.3 * shown(i + 1));
        final length = (b - a).distance;
        final margin = 9 * scale;
        for (
          var d = math.max(margin, length * part);
          d < length - margin;
          d += 6
        ) {
          canvas.drawCircle(Offset.lerp(a, b, d / length)!, 0.8, dots);
        }
      }
    }

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < count; i++) {
      final p = points[i];
      final here = i == last;
      // Lit as the light gets to it; the last one, as it lands there.
      final lit = light.back
          ? (at - i + 1).clamp(0.0, 1.0)
          : here
          ? (light.flown < 1 ? 0.0 : 1.0)
          : i <= light.from
          ? 1.0
          : ((at - i) * 5).clamp(0.0, 1.0);
      if (lit < 1) {
        // The one it goes to feels it coming.
        final near = light.flying && here
            ? math.pow(light.flown, 3).toDouble()
            : 0.0;
        ring.color = Color.lerp(
          AppColors.luna,
          color,
          near,
        )!.withValues(alpha: (0.5 + 0.5 * near) * shown(i) * (1 - lit));
        canvas.drawCircle(p, (3.6 + 1.4 * near) * scale, ring);
      }
      if (lit == 0) continue;
      // The brightest, where they are. As the light leaves it's gathered
      // there first, and then it's one more.
      final left = !light.back && light.flown < 1 && i == light.from;
      final main = whole
          ? _wholeMain
          : light.back
          ? (1 - (at - i).abs()).clamp(0.0, 1.0)
          : left
          ? 1 - (light.flown * 3).clamp(0.0, 1.0)
          : here
          ? 1.0
          : 0.0;
      final gather = left ? Curves.easeIn.transform(light.gathered) : 0.0;
      final grown = here && light.landing ? caminoSpring(light.landed) : 1.0;
      final answer = here ? 0.0 : answers(i.toDouble());
      paintCaminoStar(
        canvas,
        p,
        (3.1 + 2.1 * main) *
            scale *
            lit *
            grown *
            (1 + 0.3 * gather * main + 0.55 * answer),
        color,
        glow: scale < 0.6 && main == 0 && answer < 0.05
            ? 0
            : 0.8 + 0.7 * main + 0.6 * (gather * main + answer),
      );
      if (main > 0 && !whole) {
        final wide = math.max(scale, 0.6) * 15;
        if (here && light.landing) {
          // Its ring, traced around it.
          final t = Curves.easeInOut.transform(
            ((light.landed - 0.22) / 0.5).clamp(0.0, 1.0),
          );
          ring.color = color.withValues(alpha: 0.7);
          canvas.drawArc(
            Rect.fromCircle(center: p, radius: wide),
            -math.pi / 2,
            math.pi * 2 * t,
            false,
            ring,
          );
        } else {
          // Drawn in, into the star, before the light leaves.
          ring.color = color.withValues(
            alpha:
                0.7 * main * (left ? 1 - light.flown * 3 : 1.0).clamp(0.0, 1.0),
          );
          canvas.drawCircle(p, wide * (1 - 0.62 * gather), ring);
        }
      }
    }

    if (light.flying) _flight(canvas, light, along, scale);
    if (light.landing) {
      paintCaminoLanding(
        canvas,
        points[last],
        light.landed,
        color,
        math.max(scale, 0.6),
        seed,
      );
    }
  }

  /// How bright each star of a finished way is, next to the one they're at.
  static const _wholeMain = 0.45;

  /// A world finished.
  void _paintFinale(
    Canvas canvas,
    Size size,
    _Light light,
    ({double returned, double ran, double crowned}) f,
    List<Offset> points,
    Offset Function(double index) along,
    double scale,
  ) {
    final n = points.length, end = n - 1;
    final runs = CaminoFinale.runs(goal.stars);
    final head = CaminoFinale.ran(f.ran) * end;
    final big = math.max(scale, 0.6);
    final crowning = f.ran == 1;
    // All at once, and slowly to rest.
    final flash = crowning ? 1 - Curves.easeOutCubic.transform(f.crowned) : 0.0;

    /// Since the light passed the star [i], from 0 to 1; under 0, not yet.
    double since(int i) =>
        (light.time - CaminoFinale.sets - CaminoFinale.when(i / end) * runs) /
        CaminoFinale.bursts;

    if (flash > 0) {
      // Its light, over all of the sky it takes up.
      final box = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.width * 1.1,
        height: size.height * 1.5,
      );
      canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            box.center,
            box.height / 2,
            [color.withValues(alpha: 0.34 * flash), color.withValues(alpha: 0)],
            null,
            TileMode.clamp,
            (Matrix4.identity()
                  ..translateByDouble(box.center.dx, box.center.dy, 0, 1)
                  ..scaleByDouble(box.width / box.height, 1, 1, 1)
                  ..translateByDouble(-box.center.dx, -box.center.dy, 0, 1))
                .storage,
          ),
      );
    }

    final glow = Paint()..strokeCap = StrokeCap.round;
    final line = Paint()..strokeCap = StrokeCap.round;
    final dots = Paint();
    for (var i = 0; i < end; i++) {
      final a = points[i], b = points[i + 1];
      // Walked before, or by the light now.
      final part = i < light.from ? 1.0 : (head - i).clamp(0.0, 1.0);
      final warm = head > i
          ? math.exp(-math.max(0, head - i - 1) / math.max(1.2, end * 0.25))
          : 0.0;
      final lit = crowning ? math.max(flash, 0.0) : warm;
      void join(double to, double lit) {
        if (to <= 0) return;
        final end = Offset.lerp(a, b, to)!;
        glow
          ..strokeWidth = (5 + 5 * lit) * scale
          ..color = color.withValues(alpha: 0.16 + 0.4 * lit);
        line
          ..strokeWidth = math.max(1, (1.5 + 1.1 * lit) * scale)
          ..color = Color.lerp(
            color,
            Colors.white,
            0.85 * lit,
          )!.withValues(alpha: 0.9);
        canvas
          ..drawLine(a, end, glow)
          ..drawLine(a, end, line);
      }

      // Bright only as far as the light has gone.
      final gone = crowning ? 1.0 : (head - i).clamp(0.0, 1.0);
      if (part > gone) join(part, 0);
      join(gone, lit);
      if (part < 1) {
        dots.color = AppColors.luna.withValues(alpha: 0.3);
        final length = (b - a).distance, margin = 9 * scale;
        for (
          var d = math.max(margin, length * part);
          d < length - margin;
          d += 6
        ) {
          canvas.drawCircle(Offset.lerp(a, b, d / length)!, 0.8, dots);
        }
      }
    }

    final ring = Paint()..style = PaintingStyle.stroke;
    final gather = Curves.easeIn.transform(light.gathered);
    for (var i = 0; i < n; i++) {
      final p = points[i];
      final passed = since(i);
      final was = i <= light.from;
      if (!was && passed < 0) {
        ring
          ..strokeWidth = 1.2
          ..color = AppColors.luna.withValues(alpha: 0.5);
        canvas.drawCircle(p, 3.6 * scale, ring);
        continue;
      }
      final burst = passed < 0 ? 0.0 : 1 - passed.clamp(0.0, 1.0);
      final here = i == light.from && passed < 0;
      // Where they were, until its light is gone from there.
      final main = here
          ? 1 - (f.returned * 3).clamp(0.0, 1.0)
          : passed < 0
          ? 0.0
          : _wholeMain * (1 - burst);
      final grown = crowning && end > 0
          ? 1 +
                0.9 *
                    (caminoSpring(math.min(1, f.crowned * 1.25)) - 1).abs() *
                    (1 - f.crowned)
          : passed >= 0 && !was
          ? caminoSpring(passed.clamp(0.0, 1.0))
          : 1 + 0.5 * burst * burst;
      paintCaminoStar(
        canvas,
        p,
        (3.1 + 2.1 * main + 1.6 * flash) *
            scale *
            grown *
            (1 + 0.3 * gather * (here ? main : 0)),
        color,
        glow: scale < 0.6 && flash < 0.05 && burst < 0.05
            ? 0
            : 0.8 + 0.7 * main + 0.9 * math.max(burst, flash),
      );
      if (here && main > 0) {
        ring
          ..strokeWidth = 1.2
          ..color = color.withValues(alpha: 0.7 * main);
        canvas.drawCircle(p, big * 15 * (1 - 0.62 * gather), ring);
      }
      if (passed >= 0 && passed < 1) {
        // A ring let go as it's passed.
        ring
          ..strokeWidth = (0.4 + 1.8 * burst) * big
          ..color = color.withValues(alpha: 0.7 * burst * burst);
        canvas.drawCircle(
          p,
          (4 + 15 * Curves.easeOutCubic.transform(passed)) * big,
          ring,
        );
      }
    }

    // Back to where it all began, over the whole of it.
    if (f.returned > 0 && f.returned < 1) {
      final a = along(light.from), b = points.first;
      final over = Offset((a.dx + b.dx) / 2, -size.height * 0.35);
      Offset arc(double t) {
        final u = 1 - t;
        return a * (u * u) + over * (2 * u * t) + b * (t * t);
      }

      final t = Curves.easeInOut.transform(f.returned);
      _comet(canvas, (k) => arc(math.max(0, t - 0.34 * (1 - k))), big);
    }
    if (f.ran > 0 && !crowning) {
      final tail = math.min(head, 1.4);
      _comet(canvas, (k) => along(head - tail * (1 - k)), big);
    }

    if (!crowning || f.crowned == 1) return;
    paintCaminoLanding(canvas, points[end], f.crowned, color, big, seed);
    // Grains of light let go by every star, going up.
    final grain = Paint();
    const grains = 46;
    for (var k = 0; k < grains; k++) {
      final life = 0.55 + 0.45 * _chance(seed, 1200 + k);
      final t = f.crowned / life;
      if (t >= 1) continue;
      final p = points[k % n];
      final way = _chance(seed, 1300 + k) * math.pi * 2;
      final out = Curves.easeOutCubic.transform(t);
      final far = (8 + 24 * _chance(seed, 1400 + k)) * out;
      grain.color = Color.lerp(
        Colors.white,
        color,
        t,
      )!.withValues(alpha: 0.9 * (1 - t) * (1 - t));
      canvas.drawCircle(
        p + Offset.fromDirection(way, far) - Offset(0, 20 * t * t),
        0.6 + 1.1 * _chance(seed, 1500 + k) * (1 - t),
        grain,
      );
    }
  }

  /// A light with its tail: [at] goes from the end of it (0) to its head (1).
  void _comet(Canvas canvas, Offset Function(double k) at, double size) {
    final paint = Paint()..blendMode = BlendMode.plus;
    const pieces = 18;
    for (var k = 0; k < pieces; k++) {
      final t = (k + 1) / pieces;
      paint
        ..strokeWidth = (1 + 4.6 * t * t) * size
        ..color = Color.lerp(
          color,
          Colors.white,
          t * 0.6,
        )!.withValues(alpha: 0.5 * t * t);
      canvas.drawLine(at(k / pieces), at(t), paint);
    }
    _head(canvas, at(1), size);
  }

  void _head(Canvas canvas, Offset head, double size) {
    final reach = 17 * size;
    canvas
      ..drawCircle(
        head,
        reach,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            head,
            reach,
            [
              Colors.white.withValues(alpha: 0.75),
              color.withValues(alpha: 0.34),
              color.withValues(alpha: 0),
            ],
            const [0, 0.28, 1],
          ),
      )
      ..drawCircle(head, 2.3 * size, Paint()..color = Colors.white);
  }

  /// The light on its way: its head, a tail over the line just drawn, and
  /// the dust it leaves.
  void _flight(
    Canvas canvas,
    _Light light,
    Offset Function(double index) along,
    double scale,
  ) {
    final head = along(light.at);
    final size = math.max(scale, 0.6);
    // Longer the faster it goes.
    final tail = math.min(
      light.at - light.from,
      (0.25 + 0.65 * light.flown) * (goal.at - light.from).clamp(1, 3),
    );
    final paint = Paint()..blendMode = BlendMode.plus;
    const pieces = 18;
    for (var k = 0; k < pieces; k++) {
      final a = light.at - tail * (1 - k / pieces);
      final b = light.at - tail * (1 - (k + 1) / pieces);
      final t = (k + 1) / pieces;
      paint
        ..strokeWidth = (1 + 4.6 * t * t) * size
        ..color = Color.lerp(
          color,
          Colors.white,
          t * 0.6,
        )!.withValues(alpha: 0.5 * t * t);
      canvas.drawLine(along(a), along(b), paint);
    }
    // Dust: each grain let go as it passed, drifting off as it goes out.
    final span = goal.at - light.from;
    const grains = 16;
    for (var k = 0; k < grains; k++) {
      final born = light.from + span * (k + 0.5) / grains;
      final age = (light.at - born) / span;
      if (age <= 0 || age > 0.5) continue;
      final fade = 1 - age / 0.5;
      final way = _chance(seed, 900 + k) * math.pi * 2;
      final far = (3 + 11 * _chance(seed, 950 + k)) * (1 - fade) * size;
      canvas.drawCircle(
        along(born) + Offset.fromDirection(way, far),
        (0.5 + 0.9 * _chance(seed, 980 + k)) * size,
        Paint()
          ..color = Color.lerp(
            color,
            Colors.white,
            0.5,
          )!.withValues(alpha: 0.85 * fade),
      );
    }
    _head(canvas, head, size);
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.goal != goal ||
      old.seed != seed ||
      old.fades != fades ||
      old.whole != whole ||
      old.color != color;
}

/// How big a star is as it comes alight, [t] from 0 to 1: past its size and
/// back, like something that was struck.
double caminoSpring(double t) => t >= 1
    ? 1
    : 1 -
          math.exp(-7 * t) *
              (math.cos(13 * t) - 0.9 * math.sin(13 * t)) *
              (1 - t);

/// The light landing on a star at [p], [t] from 0 to 1: a flash, its rays
/// shooting out, two rings going off and sparks let fly.
void paintCaminoLanding(
  Canvas canvas,
  Offset p,
  double t,
  Color color,
  double scale,
  int seed,
) {
  double part(double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  final flash = 1 - Curves.easeOutCubic.transform(part(0, 0.42));
  if (flash > 0) {
    final reach = (30 + 16 * (1 - flash)) * scale;
    canvas.drawCircle(
      p,
      reach,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          p,
          reach,
          [
            Colors.white.withValues(alpha: 0.9 * flash),
            color.withValues(alpha: 0.45 * flash),
            color.withValues(alpha: 0),
          ],
          const [0, 0.3, 1],
        ),
    );
  }

  // Rays, out at once and slowly back.
  final out = Curves.easeOutCubic.transform(part(0, 0.12));
  final ray = out * (1 - Curves.easeInOut.transform(part(0.12, 0.62)));
  if (ray > 0.01) {
    for (final (turn, far) in const [
      (0.0, 34.0),
      (math.pi / 2, 24.0),
      (math.pi / 4, 12.0),
      (-math.pi / 4, 12.0),
    ]) {
      final length = far * scale * ray;
      final to = Offset.fromDirection(turn, length);
      final wide = Offset.fromDirection(turn + math.pi / 2, 1.5 * scale * ray);
      canvas.drawPath(
        Path()
          ..moveTo((p - to).dx, (p - to).dy)
          ..lineTo((p + wide).dx, (p + wide).dy)
          ..lineTo((p + to).dx, (p + to).dy)
          ..lineTo((p - wide).dx, (p - wide).dy)
          ..close(),
        Paint()
          ..blendMode = BlendMode.plus
          ..color = Color.lerp(
            color,
            Colors.white,
            0.75,
          )!.withValues(alpha: 0.9 * ray),
      );
    }
  }

  final ring = Paint()..style = PaintingStyle.stroke;
  for (final (from, to, far) in const [(0.0, 0.5, 36.0), (0.09, 0.68, 25.0)]) {
    final r = part(from, to);
    if (r == 0 || r == 1) continue;
    ring
      ..strokeWidth = (0.4 + 2.2 * (1 - r)) * scale
      ..color = color.withValues(alpha: 0.75 * (1 - r) * (1 - r));
    canvas.drawCircle(
      p,
      (5 + (far - 5) * Curves.easeOutCubic.transform(r)) * scale,
      ring,
    );
  }

  const sparks = 14;
  final line = Paint()..strokeCap = StrokeCap.round;
  for (var k = 0; k < sparks; k++) {
    final life = 0.42 + 0.4 * _chance(seed, 700 + k);
    final s = part(0, life);
    if (s == 0 || s == 1) continue;
    final way = (k + 0.7 * _chance(seed, 720 + k)) / sparks * math.pi * 2;
    final far = (17 + 27 * _chance(seed, 740 + k)) * scale;
    double at(double s) => 8 * scale + far * Curves.easeOutQuart.transform(s);
    line
      ..strokeWidth = (0.6 + 1.1 * (1 - s)) * scale
      ..color = Color.lerp(
        Colors.white,
        color,
        s,
      )!.withValues(alpha: (1 - s * s) * math.min(1, s * 12));
    canvas.drawLine(
      p + Offset.fromDirection(way, at(math.max(0, s - 0.07))),
      p + Offset.fromDirection(way, at(s)),
      line,
    );
  }
}

/// A star of a way: four points, its light around it.
void paintCaminoStar(
  Canvas canvas,
  Offset at,
  double r,
  Color color, {
  double glow = 1,
}) {
  if (glow > 0) {
    final reach = r * 4.2;
    canvas.drawCircle(
      at,
      reach,
      Paint()
        ..shader = ui.Gradient.radial(
          at,
          reach,
          [
            color.withValues(alpha: math.min(1, 0.5 * glow)),
            color.withValues(alpha: 0.12 * glow),
            color.withValues(alpha: 0),
          ],
          const [0, 0.45, 1],
        ),
    );
  }
  final waist = r * 0.22, tip = r * 2.1;
  final Offset(:dx, :dy) = at;
  final star = Path()
    ..moveTo(dx, dy - tip)
    ..quadraticBezierTo(dx + waist, dy - waist, dx + tip, dy)
    ..quadraticBezierTo(dx + waist, dy + waist, dx, dy + tip)
    ..quadraticBezierTo(dx - waist, dy + waist, dx - tip, dy)
    ..quadraticBezierTo(dx - waist, dy - waist, dx, dy - tip)
    ..close();
  canvas
    ..drawPath(star, Paint()..color = Color.lerp(color, Colors.white, 0.65)!)
    ..drawCircle(at, r * 0.62, Paint()..color = Colors.white);
}

/// What a stop is called: its name, or its number.
extension CaminoNames on AppLocalizations {
  String stopName(Camino camino, int index) =>
      camino.stops[index].name ?? caminoStop(index + 1);
}
