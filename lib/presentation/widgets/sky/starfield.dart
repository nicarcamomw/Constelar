import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/sky/meteor_showers.dart';
import '../../../domain/sky/sky_theme.dart';
import 'baked_paint.dart';
import 'glow_batch.dart';
import 'moon_phase.dart';
import 'sky_clock.dart';
import 'sky_mood.dart';
import 'sky_parallax.dart';
import 'sky_palette.dart';
import 'sky_turns.dart';
import 'sky_wheel.dart';
import 'sunny_sky.dart';

/// The sky behind every screen, in the ambiente around it: Tsuki's night
/// of stars or Sunny's warm dusk ([SunnySky]).
class Starfield extends StatelessWidget {
  const Starfield({
    super.key,
    this.seed = 7,
    this.ambiente,
    this.parallax = false,
  });

  final int seed;

  /// Its layers follow Inicio's scroll at their own depth (the shell's sky).
  final bool parallax;

  /// Forces one sky (the reveal paints both); otherwise the ambiente around.
  final Ambiente? ambiente;

  /// Every page wears the same sky: one picture painted once and shared,
  /// so opening a page never paints a sky of its own. ([seed] stays for
  /// the callers; the stars are the same everywhere, nobody compares.)
  static const skySeed = 7;

  @override
  Widget build(BuildContext context) =>
      switch (ambiente ?? AmbientScope.of(context)) {
        Ambiente.tsuki => TsukiStarfield(seed: skySeed, parallax: parallax),
        Ambiente.sunny => SunnySky(seed: skySeed, parallax: parallax),
      };
}

/// Tsuki's night. Two layers:
/// - a still one (gradient, nebulae, faint stars), painted once and cached;
/// - a living one (twinkling stars, a shooting star now and then), driven
///   by a single [SkyClock] that pauses in the background.
///
/// It follows the real sky ([TsukiTonight]): it goes round with the hours
/// ([SkyWheel]), in the hour's light, with a full Moon washing out the faint
/// stars and the year's meteor showers on their nights.
class TsukiStarfield extends StatefulWidget {
  const TsukiStarfield({super.key, this.seed = 7, this.parallax = false});

  final int seed;
  final bool parallax;

  @override
  State<TsukiStarfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<TsukiStarfield>
    with TickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  late final _Stars _stars = _Stars.of(widget.seed);
  late final _ShootingClock _shooting = _ShootingClock(this, _clock);

  /// The real sky now ([TsukiTonight.turns]). The still sky is painted
  /// again only when its hour or its Moon change (a quarter hour, a day or
  /// two) or it's further round (back in the app); a shower only changes how
  /// often meteors fall.
  late TsukiTonight _tonight;

  /// It has just gone round, unseen: painted there at once, not fading from
  /// where it was.
  var _moved = false;

  void _turned() {
    final next = TsukiTonight.turns.value;
    _moved = next.turn != _tonight.turn;
    _Meteors.shower = next.shower;
    if (next.hour != _tonight.hour ||
        next.turn != _tonight.turn ||
        next.moon != _tonight.moon) {
      setState(() => _tonight = next);
    } else {
      _tonight = next;
    }
  }

  @override
  void initState() {
    super.initState();
    TsukiTonight.turns.addListener(_turned);
    _tonight = TsukiTonight.turns.value;
    _Meteors.shower = _tonight.shower;
  }

  @override
  void dispose() {
    TsukiTonight.turns.removeListener(_turned);
    _shooting.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final palette = SkyPalette.of(SkyThemeScope.of(context));
    final still = RepaintBoundary(
      child: BakedPaint(
        painter: _StillSkyPainter(
          _stars,
          palette,
          _tonight.hour,
          _tonight.moon,
          _tonight.turn,
        ),
        cacheKey: ('tsuki-still', widget.seed),
        screen: true,
        turning: _moved ? null : skyTurning,
      ),
    );
    final living = RepaintBoundary(
      child: CustomPaint(
        painter: _LivingSkyPainter(
          _stars,
          _clock,
          palette,
          _tonight.moon,
          turn: _tonight.turn,
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        // With depth, the far sky (the Milky Way, the faint stars) drifts
        // up slower than the bright stars as Inicio scrolls.
        if (widget.parallax) ...[
          ParallaxLayer(depth: 0.01, reach: skyStillReach, child: still),
          ParallaxLayer(depth: 0.02, reach: skyLivingReach, child: living),
        ] else ...[
          still,
          living,
        ],
        // Apart, on every frame of the screen while it flies: at the
        // sky's 30 it would stutter across.
        RepaintBoundary(
          child: CustomPaint(
            painter: _ShootingStarPainter(_shooting, palette.accent),
          ),
        ),
      ],
    );
  }
}

class _Star {
  const _Star(
    this.x,
    this.y,
    this.r,
    this.phase,
    this.speed,
    this.hue, {
    this.phase2 = 0,
    this.flicker = 0,
    this.rgb = 0xFFFFFF,
  });

  /// Where it is on [SkyWheel]'s disc, from its middle.
  final double x, y;
  final double r, phase, speed;

  /// 0 = a real star's own color ([rgb]), 1 = the sky's accent.
  final int hue;

  /// A second phase, so its waves don't line up with its neighbours'.
  final double phase2;

  /// 0..1: how much fast, uneven shimmer rides on its slow breathing (the
  /// way low stars scintillate).
  final double flicker;

  /// Its color as real stars have them: blue-white, white, yellowish,
  /// orange, a few red.
  final int rgb;
}

/// The colors of real stars, hottest to coolest, and how often each
/// shows in a night sky (mostly white and blue-white, a few warm ones).
const _starColors = [
  (0xA9C1FF, 0.12), // blue-white (B)
  (0xCAD8FF, 0.20), // white-blue (A)
  (0xF4F6FF, 0.33), // white (F)
  (0xFFF0D6, 0.18), // yellowish (G)
  (0xFFD2A0, 0.11), // orange (K)
  (0xFFB27A, 0.06), // red-orange (M)
];

int _starColor(math.Random rnd) {
  var x = rnd.nextDouble();
  for (final (rgb, weight) in _starColors) {
    x -= weight;
    if (x <= 0) return rgb;
  }
  return _starColors.last.$1;
}

/// Paints Tsuki's still sky ahead of time, for a screen of [size] in
/// [theme]: the first switch back to Tsuki then only draws it.
void prewarmTsukiSky(
  Size size,
  double devicePixelRatio,
  SkyTheme theme, {
  int seed = 7,
}) => BakedPaint.prewarm(
  cacheKey: ('tsuki-still', seed),
  painter: () {
    final tonight = TsukiTonight.turns.value;
    return _StillSkyPainter(
      _Stars.of(seed),
      SkyPalette.of(theme),
      tonight.hour,
      tonight.moon,
      tonight.turn,
    );
  }(),
  // Taller by the parallax's reach, as drawn behind the tabs.
  size: Size(size.width, size.height + skyStillReach),
  devicePixelRatio: devicePixelRatio,
);

/// What of the real sky Tsuki's night shows at a time: how far round it is,
/// the hour's light, the Moon's, and the meteor shower on, if any. Each in steps (a quarter
/// hour, a tenth of the Moon's face, a twentieth of a shower), so the sky
/// is painted again only when one of them visibly changes.
class TsukiTonight {
  const TsukiTonight(this.hour, this.moon, this.shower, [this.turn = 0]);

  final SkyHour hour;

  /// How much of the Moon's face is lit, 0..1 in tenths: a full Moon
  /// lights the sky and the faint stars fade into it.
  final double moon;

  /// How far round the sky is ([SkyWheel.held]).
  final double turn;

  /// The shower on: how strong, and where its radiant is on the screen.
  final MeteorShowerTonight? shower;

  /// The one every page's night follows.
  static final turns = SkyTurns<TsukiTonight>(
    TsukiTonight.now,
    onBack: SkyWheel.letGo,
  );

  /// The sky at [SkyHour.clock]'s now, from the phone's half of the world.
  factory TsukiTonight.now() {
    final south = phoneInTheSouth();
    return TsukiTonight.at(
      SkyHour.clock(),
      south: south,
      turn: SkyWheel.held(SkyHour.clock, south: south),
    );
  }

  factory TsukiTonight.at(DateTime now, {bool south = false, double turn = 0}) {
    final s = MeteorShower.at(now, south: south);
    return TsukiTonight(
      SkyHour.at(now),
      (moonLit(moonPhase(now)) * 10).round() / 10,
      s == null
          ? null
          : (
              strength: s.strength,
              radiant: Offset(s.shower.radiantX, s.shower.radiantY),
            ),
      turn,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TsukiTonight &&
      other.hour == hour &&
      other.moon == moon &&
      other.turn == turn &&
      other.shower == shower;

  @override
  int get hashCode => Object.hash(hour, moon, turn, shower);
}

/// A shower in Tsuki's sky: how strong (0..1) and where its radiant is, as
/// fractions of the screen.
typedef MeteorShowerTonight = ({double strength, Offset radiant});

class _Stars {
  /// One set per seed, shared: the still sky's picture stays valid.
  static _Stars of(int seed) =>
      _cache.putIfAbsent(seed, () => _Stars.generate(seed));
  static final _cache = <int, _Stars>{};

  _Stars(this.faint, this.bright)
    : glows = GlowBatch(bright.length),
      cores = GlowBatch(bright.length, sprite: () => CoreSprite.image),
      spikes = GlowBatch(bright.length, sprite: () => StarSprite.image);
  final List<_Star> faint;

  /// The stars that twinkle, all drawn by [glows] in one call: each a hot
  /// core in its halo.
  final List<_Star> bright;
  final GlowBatch glows;

  /// Their sharp cores, in one more call over the halos.
  final GlowBatch cores;

  /// The few brightest ([isHero]) also wear four spikes of light, in one more
  /// call.
  final GlowBatch spikes;
  static bool isHero(_Star s) => s.r > 1.55;

  factory _Stars.generate(int seed) {
    final rnd = math.Random(seed);
    _Star star(double rMin, double rMax) {
      // Most breathe slowly; some quicker; a few shimmer fast and unevenly.
      final pace = rnd.nextDouble();
      final (speed, flicker) = pace < 0.68
          ? (0.35 + rnd.nextDouble() * 0.9, 0.0)
          : pace < 0.9
          ? (1.4 + rnd.nextDouble() * 1.6, rnd.nextDouble() * 0.3)
          : (3.5 + rnd.nextDouble() * 3.0, 0.45 + rnd.nextDouble() * 0.45);
      // Small stars far more common than big ones, as in the sky.
      final size = math.pow(rnd.nextDouble(), 2.2).toDouble();
      // Anywhere on the disc, as many in each bit of it.
      final far = math.sqrt(rnd.nextDouble());
      final round = rnd.nextDouble() * math.pi * 2;
      return _Star(
        far * math.cos(round),
        far * math.sin(round),
        rMin + size * (rMax - rMin),
        rnd.nextDouble() * math.pi * 2,
        speed,
        rnd.nextDouble() < 0.06 ? 1 : 0,
        phase2: rnd.nextDouble() * math.pi * 2,
        flicker: flicker,
        rgb: _starColor(rnd),
      );
    }

    return _Stars(
      [for (var i = 0; i < _faint * _most; i++) star(0.3, 0.9)],
      [
        // In turns: however many of them a screen takes, the same mix.
        for (var n = 0; n < _most; n++) ...[
          for (var i = 0; i < _large; i++) star(0.8, 1.8),
          // Smaller ones in between, so the whole sky breathes, not a few
          // points of it.
          for (var i = 0; i < _bright - _large; i++) star(0.45, 0.85),
        ],
      ],
    );
  }

  /// How many a screen shows, about.
  static const _faint = 260, _bright = 110, _large = 46;

  /// Made for a disc this many screens large ([SkyWheel.share]): the
  /// longest phones'.
  static const _most = 4;

  /// How many of [all], [shown] at a time, go on [wheel].
  static int _on(SkyWheel wheel, int shown, List<_Star> all) =>
      math.min(all.length, (shown * wheel.share).round());

  int faintOn(SkyWheel wheel) => _on(wheel, _faint, faint);
  int brightOn(SkyWheel wheel) => _on(wheel, _bright, bright);
}

/// A star's color: its own, or (a few) the sky's accent.
int _rgbOf(_Star s, SkyPalette p) => s.hue == 1 ? rgbOf(p.accent) : s.rgb;

Color _hue(_Star s, SkyPalette p) => Color(0xFF000000 | _rgbOf(s, p));

/// The light of the hour on Tsuki's sky, faint: a lift of blue before
/// dawn, rose and peach at the horizon as day breaks, a night a shade less
/// deep by day, amber and violet low at dusk. Changes every quarter hour,
/// and the still sky is painted again only then.
class SkyHour {
  const SkyHour(this.top, this.horizon, [this.haze = const Color(0x00B4609A)]);

  /// A veil over the top of the sky, a glow along the bottom, and the haze
  /// between that glow and the night.
  final Color top, horizon, haze;

  static const night = SkyHour(Color(0x003A5AA8), Color(0x003C6FA0));

  /// Before the sun: the top lifts, a cold light low down.
  static const _first = SkyHour(
    Color(0x1E3A5AA8),
    Color(0x244C7FC0),
    Color(0x10607AC0),
  );

  /// Peach on the horizon, rose over it, the first blue up high.
  static const dawn = SkyHour(
    Color(0x2A3F66BC),
    Color(0x4AFF9E7A),
    Color(0x2EC46A9A),
  );

  /// The same night, bluer and less deep.
  static const day = SkyHour(
    Color(0x343C70C8),
    Color(0x26438AD6),
    Color(0x124A78C8),
  );

  /// Amber low down under a violet sky.
  static const dusk = SkyHour(
    Color(0x1C4A3C9A),
    Color(0x50FF8A4E),
    Color(0x34A24FA6),
  );

  /// A last breath of violet near the horizon.
  static const _after = SkyHour(
    Color(0x0A3A3C9A),
    Color(0x228C6CFF),
    Color(0x146A50C0),
  );

  /// Where the time comes from (tests set it).
  static DateTime Function() clock = DateTime.now;

  /// Through the day: when each light is full (hours), eased between.
  static const _turns = [
    (0.0, night),
    (4.0, night),
    (5.5, _first),
    (6.75, dawn),
    (9.0, day),
    (16.5, day),
    (18.75, dusk),
    (20.5, _after),
    (22.0, night),
    (24.0, night),
  ];

  /// The light at [now], in steps of a quarter hour.
  static SkyHour at(DateTime now) {
    final h = now.hour + (now.minute ~/ 15) / 4;
    for (var i = 1; i < _turns.length; i++) {
      final (to, b) = _turns[i];
      if (h > to) continue;
      final (from, a) = _turns[i - 1];
      return lerp(a, b, Curves.easeInOut.transform((h - from) / (to - from)));
    }
    return night;
  }

  static SkyHour lerp(SkyHour a, SkyHour b, double t) {
    if (t <= 0 || a == b) return a;
    if (t >= 1) return b;
    return SkyHour(
      Color.lerp(a.top, b.top, t)!,
      Color.lerp(a.horizon, b.horizon, t)!,
      Color.lerp(a.haze, b.haze, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SkyHour &&
      other.top == top &&
      other.horizon == horizon &&
      other.haze == haze;

  @override
  int get hashCode => Object.hash(top, horizon, haze);
}

/// A soft elliptical cloud of [color] at [c], [tilt]ed: what both skies'
/// still clouds are made of. Its light falls away as a real glow's does,
/// with no edge to see.
void softCloud(
  Canvas canvas,
  Offset c,
  double rx,
  double ry,
  double tilt,
  Color color, {
  BlendMode blend = BlendMode.srcOver,
}) {
  Color at(double k) => color.withValues(alpha: math.min(1, color.a) * k);
  canvas
    ..save()
    ..translate(c.dx, c.dy)
    ..rotate(tilt)
    ..scale(1, ry / rx)
    ..drawCircle(
      Offset.zero,
      rx,
      Paint()
        ..blendMode = blend
        ..shader = ui.Gradient.radial(
          Offset.zero,
          rx,
          [at(1), at(0.72), at(0.32), at(0.08), at(0)],
          const [0, 0.25, 0.5, 0.75, 1],
        ),
    )
    ..restore();
}

class _StillSkyPainter extends CustomPainter {
  _StillSkyPainter(
    this.stars,
    this.palette, [
    this.hour = SkyHour.night,
    this.moon = 0,
    this.turn = 0,
  ]);
  final _Stars stars;
  final SkyPalette palette;
  final SkyHour hour;

  /// How much of the Moon's face is lit ([TsukiTonight.moon]).
  final double moon;

  /// How far round the stars and the Milky Way are ([TsukiTonight.turn]).
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Deep gradient: the void above, the abyss below.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          palette.gradient,
          const [0, 0.55, 1],
        ),
    );

    // Nebulae: big soft clouds of blue and violet.
    void nebula(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = ui.Gradient.radial(c, r, [
            color,
            color.withValues(alpha: 0),
          ]),
      );
    }

    final w = size.width, h = size.height;
    for (final n in palette.nebulae) {
      nebula(Offset(w * n.x, h * n.y), w * n.radius, n.color);
    }
    // Moonlight washes the Milky Way out first: at full Moon a ghost of it.
    canvas.saveLayer(
      rect,
      Paint()..color = Color.fromRGBO(0, 0, 0, 1 - 0.55 * moon),
    );
    final wheel = SkyWheel(size);
    canvas
      ..save()
      ..translate(wheel.hub.dx, wheel.hub.dy)
      ..rotate(turn)
      ..translate(-wheel.hub.dx, -wheel.hub.dy);
    _milkyWay(canvas, size, wheel);
    canvas
      ..restore()
      ..restore();
    if (palette.aurora) _aurora(canvas, size);
    _hourLight(canvas, size);
    _moonLight(canvas, size);

    // Faint stars, still. Under a bright Moon the faintest fade most, a
    // few go out; the bigger ones hold.
    final paint = Paint();
    final sin = math.sin(turn) * wheel.reach,
        cos = math.cos(turn) * wheel.reach;
    final seen = rect.inflate(1);
    for (final s in stars.faint.take(stars.faintOn(wheel))) {
      final at =
          wheel.hub + Offset(s.x * cos - s.y * sin, s.x * sin + s.y * cos);
      if (!seen.contains(at)) continue;
      final big = s.r / 0.9;
      final alpha = (0.18 + 0.42 * big) * (1 - moon * (0.7 - 0.45 * big));
      if (alpha < 0.06) continue;
      // Points, each its own color and brightness: the faint ones far off.
      paint.color = _hue(s, palette).withValues(alpha: alpha);
      canvas.drawCircle(at, s.r, paint);
    }
  }

  /// The Moon's light over the sky: a cold veil, strongest high up where
  /// she rides, a breath at new Moon and plainly there at full.
  void _moonLight(Canvas canvas, Size size) {
    if (moon < 0.05) return;
    final r = Offset.zero & size;
    const light = Color(0xFF9DB4E6);
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [
          light.withValues(alpha: 0.075 * moon),
          light.withValues(alpha: 0.02 * moon),
        ]),
    );
  }

  /// The hour's light: a veil over the top, a glow along the horizon.
  void _hourLight(Canvas canvas, Size size) {
    if (hour == SkyHour.night) return;
    final w = size.width, h = size.height;
    if (hour.top.a > 0) {
      final r = Rect.fromLTWH(0, 0, w, h * 0.45);
      canvas.drawRect(
        r,
        Paint()
          ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [
            hour.top,
            hour.top.withValues(alpha: 0),
          ]),
      );
    }
    if (hour.haze.a > 0) {
      final r = Rect.fromLTWH(0, h * 0.42, w, h * 0.58);
      canvas.drawRect(
        r,
        Paint()
          ..shader = ui.Gradient.linear(
            r.topCenter,
            r.bottomCenter,
            [
              hour.haze.withValues(alpha: 0),
              hour.haze.withValues(alpha: hour.haze.a * 0.4),
              hour.haze,
            ],
            const [0, 0.5, 1],
          ),
      );
    }
    if (hour.horizon.a > 0) {
      final c = Offset(w * 0.5, h * 1.08);
      final radius = w * 1.3;
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(
            c,
            radius,
            [
              hour.horizon,
              hour.horizon.withValues(alpha: hour.horizon.a * 0.5),
              hour.horizon.withValues(alpha: 0),
            ],
            const [0, 0.45, 1],
          ),
      );
    }
  }

  /// The Milky Way: a band of light across the sky, made the way the real
  /// one looks. Uneven glowing clouds along a diagonal, thousands of faint
  /// stars packed toward its middle, and dark lanes of dust breaking it up.
  /// Painted once with the still sky: it costs nothing per frame.
  void _milkyWay(Canvas canvas, Size size, SkyWheel wheel) {
    final rnd = math.Random(91);
    double gauss() {
      // Box-Muller: most near 0, a few far out.
      final u = math.max(1e-9, rnd.nextDouble());
      return math.sqrt(-2 * math.log(u)) *
          math.cos(2 * math.pi * rnd.nextDouble());
    }

    final w = size.width, h = size.height;
    final diag = math.sqrt(w * w + h * h);
    // Corner to corner, low on the left to high on the right, past both.
    final start = Offset(-0.2 * w, 1.02 * h);
    final end = Offset(1.2 * w, -0.02 * h);
    final span = end - start;
    final length = span.distance;
    final dir = span / length;
    final normal = Offset(-dir.dy, dir.dx);
    final angle = math.atan2(dir.dy, dir.dx);
    final band = diag * 0.17;
    Offset along(double u, double off) =>
        start + dir * (u * length) + normal * off;
    // Cool white, a breath of the sky's own light; warmer where it's dense.
    final cool = Color.lerp(const Color(0xFFDCE5FF), palette.accent, 0.2)!;
    const warm = Color(0xFFFFE6C8);
    // Brighter along one stretch of it, as the galaxy's heart is.
    double heart(double u) => math.exp(-math.pow((u - 0.56) / 0.22, 2));
    // Thinner and dimmer toward its ends.
    double fade(double u) => math.pow(math.sin(math.pi * u), 0.6).toDouble();

    void cloud(Offset c, double rx, double ry, double tilt, Color color) =>
        softCloud(canvas, c, rx, ry, tilt, color);

    // 1. The glow: many overlapping clouds, uneven, so it reads as the light
    // of countless stars and not a painted stripe. Painted [_firm] times as
    // strong on a layer of its own and laid that much fainter: so faint one
    // by one, each was rounded to whole steps of color on its way in, and
    // their edges showed as rings.
    canvas.saveLayer(
      Rect.fromCircle(center: wheel.hub, radius: wheel.reach),
      Paint()..color = const Color.fromRGBO(0, 0, 0, 1 / _firm),
    );
    for (var i = 0; i < 130; i++) {
      final u = rnd.nextDouble();
      final core = heart(u);
      final rx = band * (0.3 + rnd.nextDouble() * 0.7) * (0.75 + 0.45 * core);
      cloud(
        along(u, gauss() * band * (0.36 - 0.1 * core)),
        rx,
        rx * (0.35 + rnd.nextDouble() * 0.35),
        angle + (rnd.nextDouble() - 0.5) * 0.35,
        Color.lerp(cool, warm, core * 0.55)!.withValues(
          alpha:
              _firm *
              (0.028 + 0.15 * core) *
              fade(u) *
              (0.55 + 0.45 * rnd.nextDouble()),
        ),
      );
    }
    // Knots in it, as long looks at the real one show: rose where gas is
    // lit by the stars being born in it, blue where they already were.
    for (var i = 0; i < 16; i++) {
      final u = 0.22 + rnd.nextDouble() * 0.62;
      final rx = band * (0.1 + rnd.nextDouble() * 0.2);
      cloud(
        along(u, gauss() * band * 0.22),
        rx,
        rx * (0.5 + rnd.nextDouble() * 0.4),
        angle + (rnd.nextDouble() - 0.5) * 1.2,
        (i.isEven ? const Color(0xFFFF7FA6) : const Color(0xFF86AEFF))
            .withValues(alpha: _firm * 0.13 * fade(u)),
      );
    }
    canvas.restore();

    // 2. Star dust: thousands of tiny stars, packed toward its middle,
    // dense enough to read as grain, the way the real band does. Points in
    // a few sizes, each size one call.
    const buckets = [(0.55, 0.36), (0.8, 0.5), (1.15, 0.62)];
    final points = [for (final _ in buckets) <double>[]];
    for (var i = 0; i < 9000; i++) {
      final u = rnd.nextDouble();
      if (rnd.nextDouble() > fade(u) * (0.45 + 0.55 * heart(u))) continue;
      final p = along(u, gauss() * band * 0.34);
      if ((p - wheel.hub).distanceSquared > wheel.reach * wheel.reach) continue;
      final b = math.pow(rnd.nextDouble(), 3) * buckets.length;
      points[b.floor().clamp(0, buckets.length - 1)].addAll([p.dx, p.dy]);
    }
    for (final (i, (width, alpha)) in buckets.indexed) {
      canvas.drawRawPoints(
        ui.PointMode.points,
        Float32List.fromList(points[i]),
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = (i.isEven ? const Color(0xFFF2F4FF) : warm).withValues(
            alpha: alpha,
          ),
      );
    }

    // 3. A rift of dust down its middle: many small dark patches, winding,
    // thickest through the bright heart. It takes light away, as real dust
    // does: past the band, where there's none to take, nothing shows.
    final wind = rnd.nextDouble() * math.pi * 2;
    for (var i = 0; i < 210; i++) {
      final u = 0.1 + rnd.nextDouble() * 0.8;
      if (rnd.nextDouble() > 0.3 + 0.7 * heart(u)) continue;
      final rx = band * (0.07 + rnd.nextDouble() * 0.2);
      softCloud(
        canvas,
        along(u, math.sin(u * 9 + wind) * band * 0.12 + gauss() * band * 0.07),
        rx,
        rx * (0.25 + rnd.nextDouble() * 0.35),
        angle + (rnd.nextDouble() - 0.5) * 0.9,
        Color.fromRGBO(0, 0, 0, (0.14 + 0.2 * rnd.nextDouble()) * fade(u)),
        blend: BlendMode.dstOut,
      );
    }
  }

  /// See the glow in [_milkyWay].
  static const _firm = 3.0;

  /// Three wavering curtains of green and blue light hanging from the top.
  void _aurora(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const curtains = [
      (0.18, 0.30, Color(0x4024E0A8)),
      (0.42, 0.22, Color(0x333AA8FF)),
      (0.30, 0.38, Color(0x2E7FF5D0)),
    ];
    for (final (i, (top, depth, color)) in curtains.indexed) {
      final path = Path()..moveTo(-20, h * top);
      for (var x = 0.0; x <= w + 20; x += w / 12) {
        path.lineTo(
          x,
          h * top + math.sin(x / w * math.pi * (2 + i) + i) * h * 0.03,
        );
      }
      path
        ..lineTo(w + 20, h * (top + depth))
        ..lineTo(-20, h * (top + depth))
        ..close();
      final b = path.getBounds();
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(b.topCenter, b.bottomCenter, [
            color,
            color.withValues(alpha: 0),
          ])
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
  }

  @override
  bool shouldRepaint(_StillSkyPainter old) =>
      old.stars != stars ||
      old.palette != palette ||
      old.hour != hour ||
      old.turn != turn ||
      old.moon != moon;
}

class _LivingSkyPainter extends CustomPainter {
  _LivingSkyPainter(
    this.stars,
    this.clock,
    this.palette,
    this.moon, {
    required this.turn,
  }) : super(repaint: clock);

  final _Stars stars;
  final SkyClock clock;
  final SkyPalette palette;

  /// The Moon's light ([TsukiTonight.moon]): the smaller stars dim in it.
  final double moon;

  /// How far round they are ([TsukiTonight.turn]).
  final double turn;

  /// How bright a star is now, 0..1: its slow breathing, plus (for the
  /// shimmering ones) fast, uneven flicker on top. No two alike.
  static double _twinkle(_Star s, double t) {
    final slow =
        0.62 * math.sin(t * s.speed + s.phase) +
        0.38 * math.sin(t * s.speed * 2.3 + s.phase2);
    var v = 0.5 + 0.4 * slow;
    if (s.flicker > 0) {
      final fast =
          math.sin(t * s.speed * 3.1 + s.phase2 * 1.7) *
          math.sin(t * s.speed * 4.7 + s.phase);
      v += 0.35 * s.flicker * fast;
    }
    return v.clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final wheel = SkyWheel(size);
    final sin = math.sin(turn) * wheel.reach,
        cos = math.cos(turn) * wheel.reach;
    final count = stars.brightOn(wheel);
    final bright = stars.bright;
    var shown = 0, spiked = 0;
    for (var i = 0; i < count; i++) {
      final s = bright[i];
      final x = wheel.hub.dx + s.x * cos - s.y * sin;
      final y = wheel.hub.dy + s.x * sin + s.y * cos;
      // Round the corner, for now.
      if (x < -_edge ||
          y < -_edge ||
          x > size.width + _edge ||
          y > size.height + _edge) {
        continue;
      }
      final own = _twinkle(s, t);
      final tw = own * (1 - moon * (s.r < 0.9 ? 0.32 : 0.1));
      final rgb = _rgbOf(s, palette);
      // The halo: faint, in the star's color, widening as it brightens.
      stars.glows.set(
        shown,
        x,
        y,
        s.r * (3.4 + 1.6 * tw),
        rgb,
        0.10 + 0.32 * tw,
      );
      // The core: a sharp point, near white with a touch of its color,
      // that grows and shrinks a little as it twinkles.
      stars.cores.set(
        shown,
        x,
        y,
        s.r * (1.05 + 0.55 * tw),
        _towardWhite(rgb, 0.55),
        0.35 + 0.65 * tw,
      );
      shown++;
      if (!_Stars.isHero(s)) continue;
      // The brightest flare into faint spikes as they peak.
      final peak = math.max(0.0, own - 0.45) / 0.55;
      stars.spikes.set(
        spiked++,
        x,
        y,
        s.r * (6 + 3.5 * peak),
        rgb,
        0.12 + 0.45 * peak,
      );
    }
    stars.glows.draw(canvas, shown);
    stars.cores.draw(canvas, shown);
    stars.spikes.draw(canvas, spiked);
  }

  /// As far as the largest one's light reaches.
  static const _edge = 18.0;

  /// [rgb] mixed toward white by [k]: a hot core keeps a hint of its color.
  static int _towardWhite(int rgb, double k) {
    int ch(int shift) {
      final c = (rgb >> shift) & 0xFF;
      return (c + (255 - c) * k).round() & 0xFF;
    }

    return (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }

  @override
  bool shouldRepaint(_LivingSkyPainter old) =>
      old.stars != stars ||
      old.clock != clock ||
      old.palette != palette ||
      old.moon != moon ||
      old.turn != turn;
}

/// The shooting star's own clock: asleep between stars; while one flies
/// it ticks on every frame of the screen, on the sky's time.
/// One meteor: where it starts, which way it goes and how far, how long it
/// burns, its tint, and whether it's a fireball (bigger, shedding sparks,
/// leaving a glowing train behind).
class _Meteor {
  const _Meteor({
    required this.start,
    required this.life,
    required this.from,
    required this.dir,
    required this.length,
    required this.tint,
    required this.width,
    required this.fireball,
  });

  /// Seconds into its cycle.
  final double start, life;

  /// As fractions of the screen.
  final Offset from;

  /// Unit vector of travel.
  final Offset dir;

  /// How far it travels, in screen widths.
  final double length;
  final Color tint;
  final double width;
  final bool fireball;

  /// How long its train (and sparks) outlast it.
  double get after => fireball ? 2.2 : 0.35;

  double get end => start + life + after;
}

/// When the meteors fall: each cycle of the sky's time may hold none, one,
/// or (rarely) a burst of a few from the same point. Worked out from the
/// cycle's number, so every frame agrees.
///
/// On a real shower's nights ([shower]) more fall, as many more as the
/// shower is strong, every one flying out of its radiant: short near it
/// (coming almost straight at us), long far from it.
abstract final class _Meteors {
  static const period = 9.0;

  /// The shower on, if any (the sky sets it as the days go by).
  static MeteorShowerTonight? get shower => _shower;
  static set shower(MeteorShowerTonight? value) {
    if (value == _shower) return;
    _shower = value;
    _cachedCycle = -1;
  }

  static MeteorShowerTonight? _shower;

  /// Tints seen in real meteors: mostly white, some green (magnesium),
  /// blue, or orange (sodium).
  static const _tints = [
    (Color(0xFFFFFFFF), 0.45),
    (Color(0xFFC6FFE0), 0.18),
    (Color(0xFFBFE0FF), 0.17),
    (Color(0xFFFFCF9A), 0.20),
  ];

  static int _cachedCycle = -1;
  static List<_Meteor> _cached = const [];

  static List<_Meteor> of(int cycle) {
    if (cycle == _cachedCycle) return _cached;
    _cachedCycle = cycle;
    final rnd = math.Random(cycle * 31 + 5);
    final roll = rnd.nextDouble();
    Color tint() {
      var x = rnd.nextDouble();
      for (final (c, w) in _tints) {
        x -= w;
        if (x <= 0) return c;
      }
      return _tints.first.$1;
    }

    _Meteor one({
      required double start,
      required Offset from,
      required double angle,
      bool fireball = false,
      double? length,
    }) => _Meteor(
      start: start,
      // Quick, as real ones are: most are gone in under a second.
      life: fireball
          ? 1.1 + rnd.nextDouble() * 0.4
          : length != null
          ? 0.22 + length * 0.75 + rnd.nextDouble() * 0.1
          : 0.34 + rnd.nextDouble() * 0.36,
      from: from,
      dir: Offset(math.cos(angle), math.sin(angle)),
      length: fireball
          ? 0.6 + rnd.nextDouble() * 0.3
          : length ?? 0.3 + rnd.nextDouble() * 0.35,
      tint: tint(),
      width: fireball ? 2.2 : 1.0 + rnd.nextDouble() * 0.7,
      fireball: fireball,
    );

    // Down and to the left, give or take: out of the upper sky.
    double angle() => math.pi * (0.62 + rnd.nextDouble() * 0.2);
    Offset from() =>
        Offset(0.3 + rnd.nextDouble() * 0.75, rnd.nextDouble() * 0.35);

    final showering = _shower != null;
    final list = <_Meteor>[];
    // On a strong shower's night most of what falls is the shower's: the
    // stray ones thin out, so its radiant reads.
    if (roll < 0.18 + 0.42 * (_shower?.strength ?? 0)) {
      // a quiet stretch
    } else if (roll < 0.9 || showering) {
      // (On a shower's night the shower is the burst.)
      list.add(
        one(
          start: 0.4 + rnd.nextDouble() * 6.5,
          from: from(),
          angle: angle(),
          fireball: rnd.nextDouble() < 0.1,
        ),
      );
    } else {
      // A shower: three or four from near one point, spreading out.
      final at = from();
      final a = angle();
      final n = 3 + rnd.nextInt(2);
      var t = 0.5 + rnd.nextDouble() * 3;
      for (var i = 0; i < n; i++) {
        list.add(
          one(
            start: t += i == 0 ? 0 : 0.25 + rnd.nextDouble() * 0.6,
            from: at + Offset(rnd.nextDouble() - 0.5, rnd.nextDouble()) * 0.08,
            angle: a + (rnd.nextDouble() - 0.5) * 0.35,
          ),
        );
      }
    }
    final s = _shower;
    if (s != null) {
      // Up to three or four more a cycle at the peak, spread through it.
      final n = (s.strength * 3.2 + rnd.nextDouble()).floor();
      for (var i = 0; i < n; i++) {
        // Any way out of the radiant but straight back up.
        final a = math.pi * (-0.22 + rnd.nextDouble() * 1.44);
        final dir = Offset(math.cos(a), math.sin(a));
        // Lit some way out from it, never on it.
        final off = 0.04 + math.pow(rnd.nextDouble(), 0.8) * 0.34;
        list.add(
          one(
            start: 0.2 + rnd.nextDouble() * 7,
            from: s.radiant + dir * off,
            angle: a,
            fireball: rnd.nextDouble() < 0.05,
            length: math.min(0.5, 0.07 + off * 1.15),
          ),
        );
      }
    }
    return _cached = list;
  }

  /// Whether any meteor (or its train) is in the sky at [t] seconds.
  static bool flying(double t) {
    final cycle = (t / period).floor();
    final local = t - cycle * period;
    for (final m in of(cycle)) {
      // Woken a little early, so its first frame isn't missed.
      if (local >= m.start - 0.08 && local < m.end) return true;
    }
    return false;
  }
}

/// The meteors of a [cycle] of Tsuki's sky with [shower] on (for tests):
/// where each starts, which way it goes and how far, as fractions of the
/// screen.
@visibleForTesting
List<({Offset from, Offset dir, double length})> tsukiMeteorsOf(
  int cycle,
  MeteorShowerTonight? shower,
) {
  final was = _Meteors.shower;
  _Meteors.shower = shower;
  final list = [
    for (final m in _Meteors.of(cycle))
      (from: m.from, dir: m.dir, length: m.length),
  ];
  _Meteors.shower = was;
  return list;
}

class _ShootingClock extends ChangeNotifier {
  _ShootingClock(TickerProvider vsync, this.sky) {
    _ticker = vsync.createTicker(_tick);
    sky.addListener(_check);
  }

  final SkyClock sky;
  late final Ticker _ticker;

  /// The sky's time at this frame.
  double t = 0;

  void _check() {
    if (SkyMoods.now.value != SkyMood.full) return;
    if (!_ticker.isActive && sky.running && _Meteors.flying(sky.t)) {
      _ticker.start();
    }
  }

  void _tick(Duration _) {
    t = sky.tAt(SchedulerBinding.instance.currentFrameTimeStamp);
    if (!sky.running || !_Meteors.flying(t)) _ticker.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    sky.removeListener(_check);
    _ticker.dispose();
    super.dispose();
  }
}

/// Meteors as the eye sees them: not a comet with a ball for a head but a
/// hair-thin streak scratched fast across the sky, brightest where it is
/// burning, fading behind it in the meteor's own tint. It lights at once,
/// flickers as it breaks up, flares once near its end and goes out. A
/// faint line of where it went hangs a moment after. Fireballs are wider,
/// shed sparks, and leave a longer train. Painted only while one flies,
/// in a handful of thin shapes: next to nothing to fill.
class _ShootingStarPainter extends CustomPainter {
  _ShootingStarPainter(this.clock, this.light) : super(repaint: clock);

  final _ShootingClock clock;
  final Color light;

  static final _sparks = GlowBatch(10);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final cycle = (t / _Meteors.period).floor();
    final local = t - cycle * _Meteors.period;
    for (final m in _Meteors.of(cycle)) {
      if (local < m.start || local >= m.end) continue;
      _paintMeteor(canvas, size, m, local - m.start, _sparks);
    }
  }

  @override
  bool shouldRepaint(_ShootingStarPainter old) =>
      old.clock != clock || old.light != light;
}

final _meteorFill = Paint()..isAntiAlias = true;
final _meteorStroke = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;

/// How bright [m] burns [u] of the way through its life, 0..1: lit at once
/// as it strikes thicker air, flickering as it breaks up, one flare near
/// the end, then out in a blink.
double _meteorBrightness(_Meteor m, double u, double age) {
  final rise = Curves.easeOut.transform((u / 0.14).clamp(0.0, 1.0));
  final out = ((1 - u) / 0.1).clamp(0.0, 1.0);
  final d = (u - 0.78) / 0.09;
  final flare = 0.78 + (m.fireball ? 0.5 : 0.32) * math.exp(-d * d);
  // Two quick waves out of step: an uneven shimmer, never a steady blink.
  final seed = m.start * 17;
  final flicker =
      1 -
      0.18 *
          (0.5 + 0.5 * math.sin(age * 67 + seed)) *
          (0.5 + 0.5 * math.sin(age * 41 + seed * 1.7));
  return (rise * out * flare * flicker).clamp(0.0, 1.0);
}

void _paintMeteor(
  Canvas canvas,
  Size size,
  _Meteor m,
  double age,
  GlowBatch sparks,
) {
  final w = size.width, h = size.height;
  final from = Offset(m.from.dx * w, m.from.dy * h);
  final travel = m.length * w;
  final u = (age / m.life).clamp(0.0, 1.0);
  final alive = age < m.life;
  // At an even speed: it doesn't slow, it burns away.
  final head = from + m.dir * (travel * u);
  final b = alive ? _meteorBrightness(m, u, age) : 0.0;
  final normal = Offset(-m.dir.dy, m.dir.dx);
  // Its own dice, the same on every frame.
  final seed = (m.start * 977).floor();
  // As it heats it shifts from a sodium yellow to its own colour.
  final tint = Color.lerp(
    const Color(0xFFFFE2B0),
    m.tint,
    math.min(1, u * 2.2),
  )!;

  if (b > 0.01) {
    // The streak: as long as it has come, up to a part of its run.
    final tailLength = travel * math.min(u * 0.9, m.fireball ? 0.5 : 0.48);
    final tail = head - m.dir * tailLength;
    // A sheath of its colour, and inside it a white-hot core that is
    // shorter: the colour is seen where the core thins out.
    _needle(canvas, tail, head, normal, m.width * 0.6, [
      tint.withValues(alpha: 0),
      tint.withValues(alpha: 0.5 * b),
      tint.withValues(alpha: 0.85 * b),
    ]);
    final core = head - m.dir * (tailLength * 0.55);
    _needle(canvas, core, head, normal, m.width * 0.26, [
      Colors.white.withValues(alpha: 0),
      Colors.white.withValues(alpha: 0.7 * b),
      Colors.white.withValues(alpha: b),
    ]);
    // A thin haze over its hot end only: air lit around the head.
    final hot = head - m.dir * (tailLength * 0.35);
    canvas.drawLine(
      hot,
      head,
      _meteorStroke
        ..strokeWidth = m.width * (m.fireball ? 3.2 : 2.4)
        ..shader = ui.Gradient.linear(hot, head, [
          tint.withValues(alpha: 0),
          tint.withValues(alpha: (m.fireball ? 0.22 : 0.13) * b),
        ]),
    );
    // The head: the brightest point of the streak, a pinprick.
    if (m.fireball) {
      final r = m.width * 2.6;
      canvas.drawCircle(
        head,
        r,
        _meteorFill
          ..shader = ui.Gradient.radial(head, r, [
            tint.withValues(alpha: 0.4 * b),
            tint.withValues(alpha: 0),
          ]),
      );
    }
    canvas.drawCircle(
      head,
      m.width * (m.fireball ? 0.8 : 0.55),
      _meteorFill
        ..shader = null
        ..color = Colors.white.withValues(alpha: b),
    );
  }

  if (!m.fireball) {
    // Some break up at the end: two or three bits carry on a little
    // further, apart, and go out.
    if (seed % 3 == 0 && u > 0.82 && age < m.life + 0.22) {
      final k = ((age - m.life * 0.82) / (m.life * 0.18 + 0.22)).clamp(
        0.0,
        1.0,
      );
      final start = from + m.dir * (travel * 0.82);
      final n = 2 + seed % 2;
      for (var i = 0; i < n; i++) {
        final spread = (i - (n - 1) / 2) * 0.05;
        final dir = m.dir + normal * spread;
        final p = start + dir * (travel * (0.18 + 0.08 * k) * k * 1.1);
        final a = 0.8 * (1 - k) * (1 - k);
        canvas.drawLine(
          p - dir * (6 + 10 * (1 - k)),
          p,
          _meteorStroke
            ..strokeWidth = m.width * 0.5
            ..shader = ui.Gradient.linear(p - dir * 14, p, [
              tint.withValues(alpha: 0),
              Colors.white.withValues(alpha: a),
            ]),
        );
      }
    }
    // Where it burned, a faint line hangs a moment after it's gone.
    if (!alive) {
      final k = 1 - (age - m.life) / m.after;
      final end = from + m.dir * travel;
      final start = from + m.dir * (travel * 0.6);
      canvas.drawLine(
        start,
        end,
        _meteorStroke
          ..strokeWidth = m.width * 0.6
          ..shader = ui.Gradient.linear(start, end, [
            m.tint.withValues(alpha: 0),
            m.tint.withValues(alpha: 0.14 * k * k),
          ]),
      );
    }
    return;
  }

  // A fireball's flare lights the sky around it, for a blink.
  final d = (u - 0.78) / 0.07;
  final flash = alive ? math.exp(-d * d) : 0.0;
  if (flash > 0.02) {
    final r = w * 0.45;
    canvas.drawCircle(
      head,
      r,
      _meteorFill
        ..shader = ui.Gradient.radial(head, r, [
          m.tint.withValues(alpha: 0.1 * flash),
          m.tint.withValues(alpha: 0),
        ]),
    );
  }

  // Its train: glowing gas left along the path, that outlasts it, spreads
  // and barely stirs: bent any further it looked like a star flying in a
  // curve.
  final reach = travel * u;
  final gone = alive ? 0.0 : (age - m.life) / m.after;
  final fadeTrain = alive
      ? 0.26 * math.min(1, u * 3)
      : 0.26 * math.pow(1 - gone, 1.4).toDouble();
  if (fadeTrain > 0.005) {
    final bend = 1.5 * gone;
    final path = Path();
    const steps = 14;
    for (var i = 0; i <= steps; i++) {
      final f = 0.15 + 0.85 * i / steps;
      final wave = math.sin(f * 9 + seed + gone * 2.4) * bend * f;
      final p = from + m.dir * (reach * f) + normal * wave;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final a = from + m.dir * (reach * 0.15), z = from + m.dir * reach;
    // Gas, not a bar: a thread at its heart and wider, fainter veils over
    // it as it spreads, so it has no edge; gone at both ends once the head
    // is out (while it flies, the head covers that one).
    final tip = 0.6 * (1 - gone * 5).clamp(0.0, 1.0);
    for (final (wide, share) in const [
      (0.7, 0.4),
      (1.6, 0.26),
      (2.8, 0.18),
      (4.4, 0.1),
    ]) {
      final alpha = fadeTrain * share;
      canvas.drawPath(
        path,
        _meteorStroke
          ..strokeWidth = m.width * (0.5 + (0.5 + 2.2 * gone) * wide)
          ..shader = ui.Gradient.linear(
            a,
            z,
            [
              m.tint.withValues(alpha: 0),
              m.tint.withValues(alpha: alpha),
              m.tint.withValues(alpha: alpha * tip),
            ],
            const [0, 0.7, 1],
          ),
      );
    }
  }
  // Pieces breaking off its last stretch: carried on a little, dimming.
  final rgb = rgbOf(m.tint);
  for (var i = 0; i < sparks.length; i++) {
    final born = 0.5 + i * 0.045; // fraction of its run
    final ageOf = age - born * m.life;
    const life = 0.45;
    if (ageOf <= 0 || ageOf > life) {
      sparks.set(i, 0, 0, 0, rgb, 0);
      continue;
    }
    final k = ageOf / life;
    final p =
        from +
        m.dir * (travel * (born + 0.05 * k)) +
        normal * ((i.isEven ? 1 : -1) * (2 + i * 0.4) * k);
    sparks.set(i, p.dx, p.dy, 2.6 * (1 - k) + 0.8, rgb, 0.7 * (1 - k));
  }
  sparks.draw(canvas);
}

/// A thin wedge from [tail] (a point) to [head] ([half] wide each side),
/// shaded along it through [colors].
void _needle(
  Canvas canvas,
  Offset tail,
  Offset head,
  Offset normal,
  double half,
  List<Color> colors,
) {
  final path = Path()
    ..moveTo(tail.dx, tail.dy)
    ..lineTo(head.dx + normal.dx * half, head.dy + normal.dy * half)
    ..lineTo(head.dx - normal.dx * half, head.dy - normal.dy * half)
    ..close();
  canvas.drawPath(
    path,
    _meteorFill
      ..shader = ui.Gradient.linear(tail, head, colors, const [0, 0.6, 1]),
  );
}

/// Paints one of Tsuki's meteors [age] seconds into its flight (for
/// previews and tests): from the upper right, down to the left.
@visibleForTesting
void debugPaintTsukiMeteor(
  Canvas canvas,
  Size size, {
  required double age,
  bool fireball = false,
  Color tint = const Color(0xFFFFFFFF),
  Offset from = const Offset(0.8, 0.12),
  double angle = math.pi * 0.72,
  double? length,
  double? life,
  double start = 0,
}) {
  final m = _Meteor(
    start: start,
    life: life ?? (fireball ? 1.3 : 0.5),
    from: from,
    dir: Offset(math.cos(angle), math.sin(angle)),
    length: length ?? (fireball ? 0.75 : 0.45),
    tint: tint,
    width: fireball ? 2.2 : 1.2,
    fireball: fireball,
  );
  if (age >= m.end) return;
  _paintMeteor(canvas, size, m, age, GlowBatch(10));
}
