import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import 'baked_paint.dart';
import 'glow_batch.dart';
import 'moon_phase.dart' show phoneInTheSouth;
import 'sky_clock.dart';
import 'sky_parallax.dart';
import 'sky_turns.dart';
import 'starfield.dart' show SkyHour, softCloud;

/// Sunny's sky behind every screen: a warm dusk lit by a sun just beyond the
/// top-right corner. Same two layers as the [Starfield]:
/// - a still one (gradient, glows, faint stars, the disc of golden dust that
///   goes round the sun), painted once;
/// - a living one (two fans of sun rays swaying against each other, sparks
///   rising and sparks going round with the disc), driven by a single
///   [SkyClock] that pauses in the background and with reduced motion.
///
/// Per frame it costs two images and a few atlas calls.
///
/// Its light follows the real hour ([SunnyHour]): rose at dawn, golden by
/// day, coral as the sun sets, embers in the dark at night.
class SunnySky extends StatefulWidget {
  const SunnySky({super.key, this.seed = 7, this.parallax = false});

  final int seed;

  /// Its layers follow Inicio's scroll at their own depth (the shell's sky).
  final bool parallax;

  /// How much of its rays is drawn, 0..1: none while it opens over the other
  /// sky, whose wave brings a stronger light over them; they come out as it
  /// ends. They're a whole screen of light, and the wave already has one.
  static double raysOut = 1;

  @override
  State<SunnySky> createState() => _SunnySkyState();
}

class _SunnySkyState extends State<SunnySky>
    with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  late final _Motes _motes = _Motes.generate(widget.seed);
  final _rays = _Rays();

  /// The hour's light (painted again only when its quarter hour changes
  /// it).
  SunnyHour get _hour => SunnyHour.turns.value;

  void _turned() => setState(() {});

  @override
  void initState() {
    super.initState();
    SunnyHour.turns.addListener(_turned);
  }

  @override
  void dispose() {
    SunnyHour.turns.removeListener(_turned);
    _clock.dispose();
    _rays.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final still = RepaintBoundary(
      child: BakedPaint(
        painter: _StillSunnyPainter(widget.seed, _hour),
        cacheKey: ('sunny-still', widget.seed),
        screen: true,
        turning: skyTurning,
      ),
    );
    final living = RepaintBoundary(
      child: CustomPaint(
        painter: _LivingSunnyPainter(_motes, _clock, _rays, _hour),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.parallax) ...[
          ParallaxLayer(depth: 0.01, reach: skyStillReach, child: still),
          ParallaxLayer(depth: 0.02, reach: skyLivingReach, child: living),
        ] else ...[
          still,
          living,
        ],
      ],
    );
  }
}

/// Paints Sunny's still sky and its rays ahead of time, for a screen of
/// [size] with parallax (each layer taller by its reach, as drawn behind
/// the tabs): the first switch to Sunny then only draws them.
void prewarmSunnySky(Size size, double devicePixelRatio, {int seed = 7}) {
  BakedPaint.prewarm(
    cacheKey: ('sunny-still', seed),
    painter: _StillSunnyPainter(seed, SunnyHour.turns.value),
    size: Size(size.width, size.height + skyStillReach),
    devicePixelRatio: devicePixelRatio,
  );
  _RayFans.of(Size(size.width, size.height + skyLivingReach));
}

/// Where the sun stands, as fractions of the screen: just off the top-right.
const _sunX = 0.82, _sunY = -0.06;

/// What Sunny's dust goes round, further off than its light.
Offset _heartOf(Size size) => Offset(size.width * 1.3, -size.height * 0.14);

/// The light of the hour on Sunny's sky: rose low down at dawn, golden by
/// day, a sunset of its own that climbs from the horizon, and a night where
/// the sun has gone and its dust is left glowing like embers. Eased between,
/// in steps of a quarter hour: each step is too small to see, the day's turn
/// is not. The sun sets when it does this time of the year, more or less.
class SunnyHour {
  const SunnyHour({
    this.veil = _none,
    this.shade = _none,
    this.low = _none,
    this.rise = _none,
    this.sun = 1,
    this.stars = 1,
    this.disc = 1,
    this.embers = 1,
    this.spin = 0,
  });

  /// Over the top of the sky (light or shade), over all of it, a glow along
  /// the bottom, and the one that climbs from it at sunset.
  final Color veil, shade, low, rise;

  /// How bright the sun's glow is, the stars still out, the disc of dust and
  /// its grains, against dusk.
  final double sun, stars, disc, embers;

  /// How far round the dust has gone, in radians ([held]).
  final double spin;

  static const _none = Color(0x00000000);

  /// The one every page's sky follows.
  static final turns = SkyTurns<SunnyHour>(() {
    final now = SkyHour.clock();
    return SunnyHour.at(
      now,
      south: phoneInTheSouth(),
      spin: _held ??= spinAt(now),
    );
  }, onBack: letGo);

  /// The dust never moves on while it's looked at, as Tsuki's stars: it's
  /// only further round the next time.
  static double? _held;
  static void letGo() => _held = null;

  /// Fifteen degrees an hour or so: four times round what's seen, a day.
  static double spinAt(DateTime now) =>
      (now.hour + now.minute / 60) / 24 * 4 * _discTurn % _discTurn;

  static const dusk = SunnyHour();
  static const night = SunnyHour(
    veil: Color(0x4D030109),
    shade: Color(0x47060209),
    low: Color(0x1AFF5A2E),
    sun: 0.3,
    stars: 1.6,
    disc: 1.35,
    embers: 1.9,
  );
  static const dawn = SunnyHour(
    veil: Color(0x14FFB0C0),
    low: Color(0x38FF7E9D),
    sun: 0.92,
    stars: 0.8,
  );
  static const day = SunnyHour(
    veil: Color(0x1EFFC46A),
    low: Color(0x18FFB547),
    sun: 1.45,
    stars: 0.35,
  );
  static const sunset = SunnyHour(
    veil: Color(0x2E7A3BA8),
    low: Color(0x30FFA04A),
    rise: Color(0x5CFF5F5A),
    sun: 0.8,
    stars: 0.7,
    disc: 1.12,
    embers: 1.15,
  );

  /// When the sun comes up and goes down, on the clock: about right for
  /// where most of the phone's half of the world lives.
  static ({double up, double down}) sunAt(DateTime now, {bool south = false}) {
    final day = now.difference(DateTime(now.year, 6, 21)).inHours / 24;
    final summer = math.cos(day / 365.25 * 2 * math.pi) * (south ? -1 : 1);
    double quarter(double h) => (h * 4).round() / 4;
    return (
      up: quarter(7.1 - 0.6 * summer),
      down: quarter(19.3 + 1.5 * summer),
    );
  }

  /// The light at [now], in steps of a quarter hour.
  static SunnyHour at(DateTime now, {bool south = false, double spin = 0}) {
    final h = now.hour + (now.minute ~/ 15) / 4;
    final (:up, :down) = sunAt(now, south: south);
    // Through the day: when each light is full, eased between.
    final lights = [
      (0.0, night),
      (up - 1.7, night),
      (up, dawn),
      (up + 2.5, day),
      (down - 2.2, day),
      (down - 0.2, sunset),
      (down + 0.2, sunset),
      (down + 1.8, dusk),
      (down + 3.2, night),
      (24.0, night),
    ];
    for (var i = 1; i < lights.length; i++) {
      final (to, b) = lights[i];
      if (h > to) continue;
      final (from, a) = lights[i - 1];
      final t = to == from ? 1.0 : (h - from) / (to - from);
      return lerp(a, b, Curves.easeInOut.transform(t.clamp(0.0, 1.0)), spin);
    }
    return lerp(night, night, 0, spin);
  }

  static SunnyHour lerp(SunnyHour a, SunnyHour b, double t, [double spin = 0]) {
    double num(double x, double y) => ((x + (y - x) * t) * 100).round() / 100;
    return SunnyHour(
      veil: Color.lerp(a.veil, b.veil, t)!,
      shade: Color.lerp(a.shade, b.shade, t)!,
      low: Color.lerp(a.low, b.low, t)!,
      rise: Color.lerp(a.rise, b.rise, t)!,
      sun: num(a.sun, b.sun),
      stars: num(a.stars, b.stars),
      disc: num(a.disc, b.disc),
      embers: num(a.embers, b.embers),
      spin: spin,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SunnyHour &&
      other.veil == veil &&
      other.shade == shade &&
      other.low == low &&
      other.rise == rise &&
      other.sun == sun &&
      other.stars == stars &&
      other.disc == disc &&
      other.embers == embers &&
      other.spin == spin;

  @override
  int get hashCode =>
      Object.hash(veil, shade, low, rise, sun, stars, disc, embers, spin);
}

/// The part of its turn the disc of dust is drawn over: what the screen sees
/// of it and a little more, so it comes round again out of sight.
const _discFrom = 1.45, _discTo = 3.05, _discTurn = _discTo - _discFrom;

class _StillSunnyPainter extends CustomPainter {
  _StillSunnyPainter(this.seed, [this.hour = SunnyHour.dusk]);
  final int seed;
  final SunnyHour hour;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width, h = size.height;

    // Dusk: violet night above, an ember horizon below.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          const [Color(0xFF0B0610), Color(0xFF14090F), Color(0xFF24100D)],
          const [0, 0.55, 1],
        ),
    );
    // The hour leaning on it: a veil over the top, light or shade.
    if (hour.veil.a > 0) {
      final top = Rect.fromLTWH(0, 0, w, h * 0.6);
      canvas.drawRect(
        top,
        Paint()
          ..shader = ui.Gradient.linear(top.topCenter, top.bottomCenter, [
            hour.veil,
            hour.veil.withValues(alpha: 0),
          ]),
      );
    }

    void glow(Offset c, double r, Color color) => canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, [
          color,
          color.withValues(alpha: 0),
        ]),
    );

    final sun = Offset(w * _sunX, h * _sunY);
    glow(sun, w * 1.25, SunnyColors.sol.withValues(alpha: 0.20 * hour.sun));
    glow(sun, w * 0.55, SunnyColors.corazon.withValues(alpha: 0.10 * hour.sun));
    glow(
      Offset(w * 0.02, h * 0.58),
      w * 0.85,
      SunnyColors.alba.withValues(alpha: 0.08),
    );
    glow(
      Offset(w * 0.5, h * 1.08),
      w * 0.95,
      SunnyColors.solDeep.withValues(alpha: 0.14),
    );
    if (hour.low.a > 0) glow(Offset(w * 0.5, h * 1.1), w * 1.15, hour.low);
    // Sunset: it climbs from the horizon, coral and then rose, into the
    // violet above.
    if (hour.rise.a > 0) {
      final up = Rect.fromLTRB(0, h * 0.28, w, h);
      final rose = Color.lerp(hour.rise, const Color(0xFFC04A9A), 0.6)!;
      canvas.drawRect(
        up,
        Paint()
          ..shader = ui.Gradient.linear(
            up.bottomCenter,
            up.topCenter,
            [
              hour.rise,
              Color.lerp(
                hour.rise,
                rose,
                0.5,
              )!.withValues(alpha: hour.rise.a * 0.62),
              rose.withValues(alpha: hour.rise.a * 0.26),
              rose.withValues(alpha: 0),
            ],
            const [0, 0.3, 0.64, 1],
          ),
      );
    }
    if (hour.shade.a > 0) canvas.drawRect(rect, Paint()..color = hour.shade);

    // A few warm stars still out, fading toward the horizon.
    final rnd = math.Random(seed * 13 + 5);
    final star = Paint();
    for (var i = 0; i < 90; i++) {
      final y = math.pow(rnd.nextDouble(), 1.8) * 0.55;
      star.color = const Color(0xFFFFE6CC).withValues(
        alpha: math.min(
          1,
          (0.10 + rnd.nextDouble() * 0.35) * (1 - y / 0.55) * hour.stars,
        ),
      );
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, y * h),
        0.3 + rnd.nextDouble() * 0.7,
        star,
      );
    }
    _disc(canvas, size);
  }

  /// Sunny's own river of light, as the Milky Way is Tsuki's: the disc of
  /// golden dust that goes round its sun, seen from within it. Broad arcs of
  /// many fine rings, with dark gaps swept between them; looked into,
  /// thousands of grains. Painted once with the still sky.
  void _disc(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rnd = math.Random(seed * 41 + 11);
    double gauss() =>
        (rnd.nextDouble() + rnd.nextDouble() + rnd.nextDouble()) / 1.5 - 1;
    // It goes round something further off than the sun's own light: the arcs
    // sweep across, none hangs like a garland.
    final heart = _heartOf(size);
    Offset at(double far, double turn) =>
        heart + Offset(math.cos(turn), math.sin(turn)) * (far * h);

    // How much dust there is [far] out: its broad arcs, each of fine rings.
    double fine(double far) =>
        0.675 +
        0.13 * math.sin(far * 97) +
        0.11 * math.sin(far * 171 + 1) +
        0.085 * math.sin(far * 283 + 2);
    double thick(double far) {
      var sum = 0.0;
      for (final (mid, wide, much) in _arcs) {
        final d = (far - mid) / wide;
        sum += much * math.exp(-d * d);
      }
      return sum * fine(far);
    }

    // And along them: thicker here, thinner there, drawn out by the turning.
    double along(double far, double turn) =>
        0.7 +
        0.2 * math.sin((turn - hour.spin) * _round + far * 7) +
        0.1 * math.sin((turn - hour.spin) * _round * 2 - far * 13 + 2);
    // Gone round so far; past the far edge, it comes in again by the near.
    double round(double turn) =>
        _discFrom + (turn - _discFrom + hour.spin) % _discTurn;

    // As the sun goes it reddens: embers, that glow by themselves.
    final red = ((0.9 - hour.sun) / 0.6).clamp(0.0, 1.0);
    Color tone(double far) => Color.lerp(
      far < 0.75
          ? Color.lerp(SunnyColors.corazon, SunnyColors.sol, far / 0.75)
          : Color.lerp(
              SunnyColors.sol,
              _copper,
              math.min(1, (far - 0.75) / 0.3),
            ),
      _ember,
      red * 0.75,
    )!;

    // Its glow, strong on a layer of its own and laid faint (see Tsuki's
    // Milky Way).
    const firm = 4.0;
    final lit = (0.8 + 0.2 * hour.sun) * hour.disc;
    canvas.saveLayer(
      Offset.zero & size,
      Paint()
        ..color = const Color.fromRGBO(0, 0, 0, 1 / firm)
        ..blendMode = BlendMode.plus,
    );
    const from = _discFrom, to = _discTo, parts = 12;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringStep * h * 3;
    for (var far = _discIn; far < _discOut; far += _ringStep) {
      final much = thick(far);
      if (much < 0.02) continue;
      final color = tone(far);
      ring.shader = ui.Gradient.sweep(
        heart,
        [
          for (var i = 0; i <= parts; i++)
            color.withValues(
              alpha: math.min(
                1,
                firm *
                    _discLight *
                    lit *
                    much *
                    along(far, from + (to - from) * i / parts),
              ),
            ),
        ],
        [for (var i = 0; i <= parts; i++) i / parts],
        TileMode.clamp,
        from,
        to,
      );
      canvas.drawCircle(heart, far * h, ring);
    }
    // Loose wisps over them, so they're dust and not a drawing of rings.
    for (final (mid, wide, much) in _arcs) {
      for (var i = 0; i < 46; i++) {
        final far = mid + gauss() * wide * 1.6;
        final turn = round(from + (to - from) * rnd.nextDouble());
        final rx = w * (0.12 + 0.3 * rnd.nextDouble());
        softCloud(
          canvas,
          at(far, turn),
          rx,
          rx * (0.05 + 0.13 * rnd.nextDouble()),
          turn + math.pi / 2,
          tone(far)
              .withValues(alpha: firm * 0.07 * lit * much * along(far, turn)),
        );
      }
    }
    canvas.restore();

    // Its grains, by how bright they are: one draw each. Worked out once for
    // a size: the hour turns, they stay.
    if (_grainsFor != (seed, size, hour.spin)) {
      final grains = List.generate(6, (_) => <double>[]);
      for (final (mid, wide, much) in _arcs) {
        for (var i = 0; i < 9500 * much * much; i++) {
          final far = mid + gauss() * wide * 2.5;
          final turn = round(from + (to - from) * rnd.nextDouble());
          final keep = rnd.nextDouble(), bright = rnd.nextDouble();
          final p = at(far, turn);
          if (p.dx < 0 || p.dx > w || p.dy < 0 || p.dy > h) continue;
          final a = along(far, turn);
          if (keep > fine(far) * a * a * 1.7) continue;
          final k = (math.pow(bright, 13) * 5.99).floor();
          grains[k]
            ..add(p.dx)
            ..add(p.dy);
        }
      }
      _grains = [for (final g in grains) Float32List.fromList(g)];
      _grainsFor = (seed, size, hour.spin);
    }
    for (final (k, points) in _grains.indexed) {
      canvas.drawRawPoints(
        ui.PointMode.points,
        points,
        Paint()
          ..strokeCap = StrokeCap.round
          ..blendMode = BlendMode.plus
          ..strokeWidth = 0.6 + 0.2 * k
          ..color = Color.lerp(
            Color.lerp(SunnyColors.sol, _ember, red * 0.8)!,
            Color.lerp(const Color(0xFFFFF0D8), const Color(0xFFFFB676), red)!,
            k / 6,
          )!.withValues(alpha: math.min(1, (0.2 + 0.13 * k) * hour.embers)),
      );
    }
  }

  static var _grains = <Float32List>[];
  static (int, Size, double)? _grainsFor;

  /// Once round what's seen of it.
  static const _round = 2 * math.pi / _discTurn;

  /// The arcs of the disc: how far out (of the screen's height), how wide,
  /// and how much dust.
  static const _arcs = [
    (0.485, 0.042, 0.75),
    (0.715, 0.075, 1.0),
    (0.885, 0.035, 0.6),
    (1.08, 0.060, 0.5),
  ];
  static const _discIn = 0.38, _discOut = 1.24, _ringStep = 0.0046;
  static const _discLight = 0.115;

  static const _copper = Color(0xFFFF8E5E), _ember = Color(0xFFFF6A32);

  @override
  bool shouldRepaint(_StillSunnyPainter old) =>
      old.seed != seed || old.hour != hour;
}

/// The rays of one sky as they sway: two fans ([_RayFans]) laid together
/// into one soft picture, and that laid on every frame. Each sky its own:
/// two on screen (a page opening over another) are at their own size and
/// moment.
class _Rays {
  ui.Image? _both;
  int? _at;
  Size? _size;

  /// They sway so slowly that a few times a second is as smooth as every
  /// frame, and soft enough for a quarter of the points.
  static const _perSecond = 10, _bothScale = 0.25;

  /// Lays them at [t] seconds over [size]. Two fans each larger than the
  /// screen, added on every frame, were its two dearest layers; this is one.
  void lay(Canvas canvas, Size size, double t, double sun) {
    final at = (t * _perSecond).floor();
    if (_both == null || at != _at || size != _size) {
      final fans = _RayFans.of(size);
      final recorder = ui.PictureRecorder();
      final c = Canvas(recorder)..scale(_bothScale);
      final sun = Offset(size.width * _sunX, size.height * _sunY);
      for (final (image, turn) in [
        (fans.a, math.sin(t * 0.07) * 0.045),
        (fans.b, 0.03 - math.sin(t * 0.05 + 1.3) * 0.06),
      ]) {
        c
          ..save()
          ..translate(sun.dx, sun.dy)
          ..rotate(turn);
        fans.draw(c, image);
        c.restore();
      }
      final picture = recorder.endRecording();
      final next = picture.toImageSync(
        (size.width * _bothScale).ceil(),
        (size.height * _bothScale).ceil(),
      );
      picture.dispose();
      _both?.dispose();
      _both = next;
      _at = at;
      _size = size;
    }
    final both = _both!;
    canvas.drawImageRect(
      both,
      Rect.fromLTWH(0, 0, both.width.toDouble(), both.height.toDouble()),
      Rect.fromLTWH(0, 0, both.width / _bothScale, both.height / _bothScale),
      _laid..color = Color.fromRGBO(0, 0, 0, math.min(1, sun)),
    );
  }

  static final _laid = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.low;

  void dispose() {
    _both?.dispose();
    _both = null;
  }
}

/// Two fans of rays, painted once into small images and only turned after: a
/// soft image costs the GPU far less each frame than the wedges' gradient
/// over half the screen. Kept and shared by every Sunny sky: coming back to
/// Sunny doesn't paint them again.
///
/// Skies of nearly one height (the tabs' reaches a little past the bottom,
/// a page's doesn't) share the same ones. Kept for one exact size, two such
/// skies on screen threw away each other's and painted both, blur and all,
/// on every frame of a page opening or closing.
class _RayFans {
  _RayFans._(this.side) {
    final length = side * 1.5;
    // The wedges point down and to the left of the sun, a little past
    // straight left.
    bounds = Rect.fromLTRB(-length, -length * 0.08, length * 0.02, length);
    a = _fan(length, 9, 1);
    b = _fan(length, 7, 2);
  }

  /// The longest side of the sky they were painted for.
  final double side;
  late final ui.Image a, b;

  /// Where a fan lies around the sun, in logical pixels.
  late final Rect bounds;

  /// The rays are soft light: half the logical pixels is plenty.
  static const _scale = 0.5;

  /// Last used first; more than one only if the screen changes shape.
  static final _kept = <_RayFans>[];
  static const _keep = 3;

  /// How many times they've been painted (for tests).
  static int painted = 0;

  static _RayFans of(Size size) {
    final side = size.longestSide;
    final i = _kept.indexWhere((f) => side <= f.side && side >= f.side * 0.85);
    if (i == 0) return _kept.first;
    final fans = i < 0 ? _RayFans._(side) : _kept.removeAt(i);
    if (i < 0) painted++;
    _kept.insert(0, fans);
    if (_kept.length > _keep) {
      _kept.removeLast()
        ..a.dispose()
        ..b.dispose();
    }
    return fans;
  }

  /// [count] thin wedges from the origin toward the lower left.
  ui.Image _fan(double length, int count, int seed) {
    final rnd = math.Random(seed * 31);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(_scale)
      ..translate(-bounds.left, -bounds.top);
    // Faint and soft-edged: light in the air, not stripes on the screen.
    // The blur costs nothing each frame, it's baked into the image.
    final paint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
      ..shader = ui.Gradient.radial(
        Offset.zero,
        length,
        [
          SunnyColors.sol.withValues(alpha: 0.065),
          SunnyColors.sol.withValues(alpha: 0.022),
          SunnyColors.sol.withValues(alpha: 0),
        ],
        const [0, 0.4, 1],
      );
    final path = Path();
    for (var i = 0; i < count; i++) {
      final angle =
          math.pi * (0.55 + 0.45 * (i + rnd.nextDouble() * 0.6) / count);
      final half = 0.012 + rnd.nextDouble() * 0.03;
      final len = length * (0.55 + rnd.nextDouble() * 0.45);
      path
        ..moveTo(0, 0)
        ..lineTo(math.cos(angle - half) * len, math.sin(angle - half) * len)
        ..lineTo(math.cos(angle + half) * len, math.sin(angle + half) * len)
        ..close();
    }
    canvas.drawPath(path, paint);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (bounds.width * _scale).ceil(),
      (bounds.height * _scale).ceil(),
    );
    picture.dispose();
    return image;
  }

  /// Draws [image] where its fan lies, the canvas already at the sun.
  void draw(Canvas canvas, ui.Image image) => canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    bounds,
    _light,
  );

  static final _light = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.low;
}

/// How many times Sunny's rays have been painted (each a blur over more than
/// the screen).
@visibleForTesting
int get debugSunnyRaysPainted => _RayFans.painted;

/// A few warm stars still out in the dusk, low and faint, twinkling.
class _WarmStars {
  _WarmStars(math.Random rnd, this.count)
    : x = List.generate(count, (_) => rnd.nextDouble()),
      y = List.generate(count, (_) => math.pow(rnd.nextDouble(), 1.5) * 0.42),
      r = List.generate(count, (_) => 0.6 + rnd.nextDouble() * 0.9),
      phase = List.generate(count, (_) => rnd.nextDouble() * math.pi * 2),
      speed = List.generate(count, (_) => 0.4 + rnd.nextDouble() * 1.6),
      halos = GlowBatch(count),
      cores = GlowBatch(count, sprite: () => CoreSprite.image);

  final int count;
  final List<double> x, r, phase, speed;
  final List<num> y;
  final GlowBatch halos, cores;

  void paint(Canvas canvas, double w, double h, double t, double bright) {
    for (var i = 0; i < count; i++) {
      final tw =
          0.55 +
          0.3 * math.sin(t * speed[i] + phase[i]) +
          0.15 * math.sin(t * speed[i] * 2.6 + phase[i] * 1.7);
      final px = x[i] * w, py = y[i] * h;
      // Fainter toward the bright side of the sky, where the sun is.
      final dim = math.min(1.0, (1 - 0.6 * x[i]) * bright);
      halos.set(i, px, py, r[i] * (3 + 1.5 * tw), 0xFFD6A8, 0.18 * tw * dim);
      cores.set(i, px, py, r[i] * (1 + 0.4 * tw), 0xFFF2DD, 0.7 * tw * dim);
    }
    halos.draw(canvas);
    cores.draw(canvas);
  }
}

class _Motes {
  _Motes(this.far, this.near, this.round, this.stars);

  final _Dust far, near;
  final _Orbiting round;
  final _WarmStars stars;

  factory _Motes.generate(int seed) {
    final rnd = math.Random(seed * 7 + 1);
    final hues = [
      rgbOf(SunnyColors.sol),
      rgbOf(SunnyColors.corazon),
      rgbOf(SunnyColors.alba),
    ];
    return _Motes(
      // Far sparks: tiny, many, slow.
      _Dust.generate(rnd, hues, 34, rise: 0.006, size: 0.45, spread: 0.75),
      // A few nearer embers: a touch bigger and quicker, never a disc
      // over what's read.
      _Dust.generate(rnd, hues, 10, rise: 0.009, size: 0.9, spread: 0.7),
      _Orbiting(rnd, hues, 30),
      _WarmStars(rnd, 16),
    );
  }
}

/// Specks of warm light: each a sharp, nearly white point (a [CoreSprite])
/// in a faint halo of its color, as a spark is seen, not a blurred blob.
/// Two atlas draws for all of them, from buffers made once.
class _Dust {
  _Dust(
    this.x,
    this.y,
    this.speed,
    this.drift,
    this.phase,
    this.r,
    this.rgb,
    this.hot,
    this.halos,
    this.cores,
  );

  final List<double> x, y, speed, drift, phase, r;
  final List<int> rgb, hot;
  final GlowBatch halos, cores;

  factory _Dust.generate(
    math.Random rnd,
    List<int> hues,
    int count, {
    required double rise,
    required double size,
    required double spread,
  }) {
    List<double> list(double Function() f) => List.generate(count, (_) => f());
    final rgb = List.generate(count, (_) {
      final h = rnd.nextDouble();
      return hues[h < 0.62 ? 0 : (h < 0.88 ? 1 : 2)];
    });
    // The core: its color halfway to white, hot but still warm.
    int whiter(int c, int shift) =>
        ((((c >> shift) & 0xFF) + 255) ~/ 2) << shift;
    return _Dust(
      list(rnd.nextDouble),
      list(rnd.nextDouble),
      list(() => rise + rnd.nextDouble() * rise * 2.4),
      list(() => 0.004 + rnd.nextDouble() * 0.018),
      list(() => rnd.nextDouble() * math.pi * 2),
      list(() => size + rnd.nextDouble() * spread),
      rgb,
      [for (final c in rgb) whiter(c, 16) | whiter(c, 8) | whiter(c, 0)],
      GlowBatch(count),
      GlowBatch(count, sprite: () => CoreSprite.image),
    );
  }

  /// Rises, sways, twinkles ([twinkle] how much), and fades in and out at
  /// the top and bottom. [halo] is how far its glow reaches, in core
  /// radii, at [haloAlpha].
  void paint(
    Canvas canvas,
    double w,
    double h,
    double t, {
    required double alpha,
    required double twinkle,
    double halo = 6,
    double haloAlpha = 0.3,
  }) {
    for (var i = 0; i < cores.length; i++) {
      final k = (y[i] - t * speed[i]) % 1.0;
      final sway = math.sin(t * 0.35 + phase[i]) * drift[i];
      final px = (x[i] + sway) * w;
      final py = k * h;
      final edge = math.min(1.0, math.min(k, 1 - k) * 6);
      final tw =
          1 -
          twinkle *
              (0.5 +
                  0.3 * math.sin(t * 1.7 + phase[i] * 3) +
                  0.2 * math.sin(t * 4.1 + phase[i] * 5));
      final a = alpha * tw * edge;
      // The core sprite's hard edge sits at about half its radius.
      cores.set(i, px, py, r[i] * 2, hot[i], a);
      halos.set(i, px, py, r[i] * halo, rgb[i], a * haloAlpha);
    }
    halos.draw(canvas);
    cores.draw(canvas);
  }
}

/// Sparks that go round with the disc ([_StillSunnyPainter._arcs]), the
/// nearer its heart the quicker, as what orbits does.
class _Orbiting {
  _Orbiting(math.Random rnd, List<int> hues, this.count)
    : far = List.generate(
        count,
        (i) => 0.5 + 0.62 * ((i + rnd.nextDouble()) / count),
      ),
      turn = List.generate(count, (_) => rnd.nextDouble()),
      phase = List.generate(count, (_) => rnd.nextDouble() * math.pi * 2),
      r = List.generate(count, (_) => 0.5 + rnd.nextDouble() * 0.8),
      rgb = List.generate(count, (_) => hues[rnd.nextInt(2)]),
      halos = GlowBatch(count),
      cores = GlowBatch(count, sprite: () => CoreSprite.image);

  final int count;
  final List<double> far, turn, phase, r;
  final List<int> rgb;
  final GlowBatch halos, cores;

  /// The part of the turn the screen can see, and how much of it the
  /// quickest go through in a second.
  static const _from = 1.4, _seen = 1.75, _pace = 0.0045;

  void paint(Canvas canvas, Size size, double t, double alpha) {
    final heart = _heartOf(size);
    for (var i = 0; i < count; i++) {
      final f = far[i];
      final k = (turn[i] + t * _pace / (f * math.sqrt(f))) % 1.0;
      final a = _from + _seen * k;
      final x = heart.dx + math.cos(a) * f * size.height;
      final y = heart.dy + math.sin(a) * f * size.height;
      final lit =
          alpha *
          math.min(1.0, math.min(k, 1 - k) * 8) *
          (0.7 + 0.3 * math.sin(t * 1.1 + phase[i]));
      halos.set(i, x, y, r[i] * 7, rgb[i], lit * 0.42);
      cores.set(i, x, y, r[i] * 2, 0xFFF0D8, lit);
    }
    halos.draw(canvas);
    cores.draw(canvas);
  }
}

class _LivingSunnyPainter extends CustomPainter {
  _LivingSunnyPainter(this.motes, this.clock, this.rays, this.hour)
    : super(repaint: clock);

  final SunnyHour hour;

  final _Motes motes;
  final SkyClock clock;
  final _Rays rays;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;

    // Rays: two fans swaying against each other, so the light shimmers.
    if (SunnySky.raysOut > 0) {
      rays.lay(canvas, size, t, hour.sun * SunnySky.raysOut);
    }

    // A few warm stars still out, low in the dusk.
    motes.stars.paint(canvas, w, h, t, hour.stars);

    // Dust: far sparks that twinkle, then the nearer embers over them.
    motes.far.paint(
      canvas,
      w,
      h,
      t,
      alpha: 0.8,
      twinkle: 0.6,
      halo: 6,
      haloAlpha: 0.45,
    );
    motes.round.paint(canvas, size, t, 0.85);
    motes.near.paint(
      canvas,
      w,
      h,
      t,
      alpha: 0.7,
      twinkle: 0.25,
      halo: 7,
      haloAlpha: 0.3,
    );
  }

  @override
  bool shouldRepaint(_LivingSunnyPainter old) =>
      old.motes != motes ||
      old.clock != clock ||
      old.rays != rays ||
      old.hour != hour;
}
