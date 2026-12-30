import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/logic/body_tone.dart';
import '../../../domain/sunny/la_mancha.dart';
import '../../../l10n/l10n.dart';
import 'body_fade.dart';
import 'celestial.dart';
import 'sky_clock.dart';

/// Sunny, the solar planet: the real Sun as NASA's Solar Dynamics
/// Observatory saw it, a time-lapse whose loops of plasma really move
/// ([SolarLoop]); in [SunnyLook.visible], that same moving texture worn in
/// the photosphere's colors (La Mancha its only dark place). All shimmer
/// with heat and wear a flickering corona and prominences off their rim,
/// with the light of every watched world spiralling in.
///
/// Drawn by the GPU (`shaders/sunny.frag`). When [interactive], a tap sets
/// off a flare where it lands (rings, a ripple across its face, sparks) and
/// a horizontal drag turns it round its axis under the finger. La Mancha
/// turns with it. Where the GPU program can't
/// run, a canvas version stands in: its costly parts made once per size
/// (the body and granules rasterized, the corona recorded), then only turned.
class SunnySun extends StatefulWidget {
  const SunnySun({
    super.key,
    this.size = 160,
    this.flow = 1,
    this.interactive = false,
    this.look = SunnyLook.dorado,
    this.onMancha,
    this.flareOnArrival = false,
    this.motion,
    this.dust = true,
    this.half,
    this.tone = BodyTone.none,
    this.detail = 1,
  });

  final double size;

  /// Which Sun: visible light, or one of SDO's.
  final SunnyLook look;

  /// A tap on La Mancha, its dead zone (only when [interactive]).
  final VoidCallback? onMancha;

  /// Flares once as it appears (a new Ciclo arriving).
  final bool flareOnArrival;

  /// 0..1: how strong the stream of light is.
  final double flow;

  /// Answers taps and drags.
  final bool interactive;

  /// Turns with this instead of on its own: two bodies that share it move as
  /// one.
  final CelestialMotion? motion;

  /// The light flowing into it.
  final bool dust;

  /// Only its side this way from the middle shows (see
  /// [CelestialShaderPainter.half]).
  final CelestialHalf? half;

  /// The hour's tone over its colors (see [BodyTone.sunAt]); its own when
  /// none.
  final BodyTone tone;

  /// How much of its size it's seen at (see [CelestialShaderPainter.detail]).
  final double detail;

  @override
  State<SunnySun> createState() => _SunnySunState();
}

class _SunnySunState extends State<SunnySun> with TickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  // A sphere on its axis, all the way round in about two minutes.
  late final _pace = widget.motion == null ? SkyPace(_clock, this) : null;
  late final _motion =
      widget.motion ?? CelestialMotion(_clock, speed: 0.05, pace: _pace);
  final _shader = CelestialShaders.sunny?.fragmentShader();
  final _pictures = CelestialPictures();
  _SunParts? _parts;
  // The light falling into it takes the color of its Ciclo: warm white for
  // the photosphere, red and orange for the chromosphere, gold for the
  // corona.
  static final _inflows = {
    SunnyLook.visible: Inflow(
      count: 44,
      seed: 41,
      colors: const [SunnyColors.corazon, SunnyColors.sol, SunnyColors.alba],
      weights: const [0.55, 0.35, 0.1],
    ),
    SunnyLook.plasma: Inflow(
      count: 44,
      seed: 43,
      colors: const [SunnyColors.solDeep, Color(0xFFFF4A2B), SunnyColors.sol],
      weights: const [0.5, 0.3, 0.2],
    ),
    SunnyLook.dorado: Inflow(
      count: 44,
      seed: 47,
      colors: const [SunnyColors.sol, Color(0xFFFFD86B), SunnyColors.corazon],
      weights: const [0.55, 0.3, 0.15],
    ),
  };

  Inflow get _inflow => _inflows[widget.look]!;

  late final _burst = Burst(colors: _sparks[widget.look]!);
  static const _sparks = {
    SunnyLook.visible: [SunnyColors.corazon, SunnyColors.sol, SunnyColors.alba],
    SunnyLook.plasma: [SunnyColors.sol, Color(0xFFFF4A2B), SunnyColors.corazon],
    SunnyLook.dorado: [SunnyColors.corazon, Color(0xFFFFD86B), SunnyColors.sol],
  };

  /// La Mancha where it shows now.
  (double, double, double) _mancha() => LaMancha.at(_motion.angle);

  /// What only the Sun gives its program, read as it's painted: its
  /// frames, La Mancha, the tone of now.
  void _bind(ui.FragmentShader shader, double t) {
    final blank = CelestialShaders.blank;
    final (face, next, mix) =
        SolarLoop.of(widget.look).at(t) ?? (blank, blank, 0.0);
    final (mx, my, facing) = _mancha();
    const k = CelestialShaderPainter.firstOwnUniform;
    final tone = widget.tone;
    shader
      ..setFloat(k + 4, tone.r)
      ..setFloat(k + 5, tone.g)
      ..setFloat(k + 6, tone.b)
      ..setFloat(k + 7, tone.wash)
      ..setFloat(k, mix)
      ..setFloat(k + 1, mx)
      ..setFloat(k + 2, my)
      // Behind the Sun: nothing to draw.
      ..setFloat(k + 3, facing > 0 ? LaMancha.radius : 0)
      ..setImageSampler(0, face, filterQuality: FilterQuality.low)
      ..setImageSampler(1, next, filterQuality: FilterQuality.low);
  }

  @override
  void initState() {
    super.initState();
    if (widget.flareOnArrival) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _motion.touch();
      });
    }
  }

  @override
  void dispose() {
    if (widget.motion == null) _motion.dispose();
    _pace?.dispose();
    _clock.dispose();
    _shader?.dispose();
    _pictures.dispose();
    _parts?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _clock.attach(context);
    final fade = BodyFade.of(context);
    final radius = widget.size / 2;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final sun = CelestialGestures(
      motion: _motion,
      radius: radius,
      label: 'Sunny',
      enabled: widget.interactive,
      onTapAt: widget.onMancha == null
          ? null
          : (local) {
              final box = widget.size * 2.2;
              final q = (local - Offset(box / 2, box / 2)) / radius;
              final hit = LaMancha.contains(q.dx, q.dy, angle: _motion.angle);
              if (!hit) return false;
              widget.onMancha!();
              return true;
            },
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size * 2.2,
          // Its face may still be on its way: it redraws when it comes.
          child: ValueListenableBuilder(
            valueListenable: CelestialShaders.ready,
            builder: (context, _, _) {
              final shader = _shader;
              final loop = SolarLoop.of(widget.look);
              if (!loop.ready) loop.prime().ignore();
              fade?.byItself = shader != null && loop.ready;
              final CustomPainter painter;
              if (shader != null && loop.ready) {
                painter = CelestialShaderPainter(
                  shader: shader,
                  pictures: _pictures,
                  style: widget.look == SunnyLook.visible ? 2 : 1,
                  // One for the State: a rebuild (a new tone) doesn't
                  // paint on its own, the sky's next beat does.
                  bind: _bind,
                  tone: widget.tone,
                  clock: _clock,
                  motion: _motion,
                  radius: radius,
                  flow: widget.flow,
                  inflow: widget.dust ? _inflow : null,
                  burst: _burst,
                  half: widget.half,
                  pixelRatio: dpr * widget.detail,
                  detail: widget.detail,
                  fade: fade,
                );
              } else {
                final parts = _parts ??= _SunParts();
                parts.ensure(radius, dpr);
                painter = _SunPainter(_clock, parts, _inflow, widget.flow);
              }
              return CustomPaint(painter: painter);
            },
          ),
        ),
      ),
    );
    final onMancha = widget.onMancha;
    if (!widget.interactive || onMancha == null) return sun;
    // La Mancha, reachable with a screen reader too, where it shows now
    // (moved by layout alone, frame by frame: nothing is rebuilt).
    final reach = LaMancha.radius * 2.2 * radius;
    return Stack(
      children: [
        sun,
        // Its own layer: moved on every beat, it would otherwise have the
        // whole sun drawn over with it.
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomSingleChildLayout(
              delegate: _ManchaSpot(_clock, _mancha, radius, reach),
              child: Semantics(
                button: true,
                label: context.l.manchaSemantics,
                onTap: onMancha,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Puts La Mancha's spot for touch and screen readers where it shows.
class _ManchaSpot extends SingleChildLayoutDelegate {
  _ManchaSpot(this.clock, this.where, this.radius, this.reach)
    : super(relayout: clock);

  final SkyClock clock;
  final (double, double, double) Function() where;
  final double radius, reach;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(Size.square(reach * 2));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final (x, y, _) = where();
    return size.center(Offset.zero) +
        Offset(x, y) * radius -
        Offset(reach, reach);
  }

  @override
  bool shouldRelayout(_ManchaSpot old) =>
      old.radius != radius || old.reach != reach || old.clock != clock;
}

/// Everything about the sun that doesn't move by itself.
class _SunParts {
  double? _radius, _dpr;
  ui.Image? body, granules;
  ui.Picture? glow, corona, flares;

  double get radius => _radius!;

  void ensure(double radius, double dpr) {
    if (radius == _radius && dpr == _dpr) return;
    dispose();
    _radius = radius;
    _dpr = dpr;
    body = _raster(radius, dpr, _paintBody);
    granules = _raster(radius, dpr, _paintGranules);
    glow = _record((c) => _paintGlow(c, radius));
    corona = _record((c) => _paintCorona(c, radius));
    flares = _record((c) => _paintFlares(c, radius));
  }

  static ui.Picture _record(void Function(Canvas) paint) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    return recorder.endRecording();
  }

  /// A disc of [radius] painted around its own center, as an image at the
  /// screen's density.
  static ui.Image _raster(
    double radius,
    double dpr,
    void Function(Canvas, double) paint,
  ) {
    final side = (radius * 2 * dpr).ceil();
    final picture = _record((c) {
      c
        ..scale(dpr)
        ..translate(radius, radius);
      paint(c, radius);
    });
    final image = picture.toImageSync(side, side);
    picture.dispose();
    return image;
  }

  static void _paintBody(Canvas canvas, double r) {
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-r * 0.3, -r * 0.35),
          r * 1.55,
          const [
            SunnyColors.corazon,
            Color(0xFFFFE29A),
            SunnyColors.sol,
            SunnyColors.solDeep,
            Color(0xFFB8401F),
          ],
          const [0, 0.22, 0.5, 0.82, 1],
        ),
    );
    // Limb darkening: the edge of a sun is redder and dimmer.
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          r,
          [
            const Color(0x00000000),
            const Color(0xFF8A2A12).withValues(alpha: 0.35),
          ],
          const [0.72, 1],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = SunnyColors.corazon.withValues(alpha: 0.6),
    );
  }

  /// Bright and dark cells, blurred: baked once, turned slowly after.
  static void _paintGranules(Canvas canvas, double r) {
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    final rnd = math.Random(17);
    final cell = Paint()
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06);
    for (var i = 0; i < 26; i++) {
      final d = math.sqrt(rnd.nextDouble()) * r * 0.95;
      final a = rnd.nextDouble() * math.pi * 2;
      final bright = rnd.nextDouble() < 0.6;
      cell.color = bright
          ? SunnyColors.corazon.withValues(
              alpha: 0.10 + rnd.nextDouble() * 0.14,
            )
          : const Color(0xFF9A3416)
                .withValues(alpha: 0.10 + rnd.nextDouble() * 0.12);
      canvas.drawCircle(
        Offset(math.cos(a) * d, math.sin(a) * d),
        r * (0.06 + rnd.nextDouble() * 0.14),
        cell,
      );
    }
  }

  static void _paintGlow(Canvas canvas, double r) {
    final g = r * 2.05;
    canvas.drawCircle(
      Offset.zero,
      g,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          g,
          [
            SunnyColors.sol.withValues(alpha: 0.34),
            SunnyColors.alba.withValues(alpha: 0.07),
            const Color(0x00000000),
          ],
          const [0.35, 0.68, 1],
        ),
    );
  }

  /// Tapered rays around the disc, brightest at its edge.
  static void _paintCorona(Canvas canvas, double r) {
    final rnd = math.Random(5);
    final path = Path();
    const count = 30;
    for (var i = 0; i < count; i++) {
      final a = math.pi * 2 * (i + rnd.nextDouble() * 0.5) / count;
      final len = r * (1.22 + rnd.nextDouble() * 0.5);
      final half = 0.035 + rnd.nextDouble() * 0.04;
      path
        ..moveTo(math.cos(a - half) * r * 0.92, math.sin(a - half) * r * 0.92)
        ..lineTo(math.cos(a) * len, math.sin(a) * len)
        ..lineTo(math.cos(a + half) * r * 0.92, math.sin(a + half) * r * 0.92)
        ..close();
    }
    canvas.drawPath(
      path,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          Offset.zero,
          r * 1.75,
          [
            SunnyColors.corazon.withValues(alpha: 0.42),
            SunnyColors.sol.withValues(alpha: 0.15),
            SunnyColors.sol.withValues(alpha: 0),
          ],
          const [0.52, 0.72, 1],
        ),
    );
  }

  /// Two low arches of fire rising off the edge: a wide soft glow under a
  /// thin bright core, both springing from the rim.
  static void _paintFlares(Canvas canvas, double r) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.plus;
    for (final (angle, size, width) in const [
      (-0.9, 0.2, 3.0),
      (2.3, 0.14, 2.2),
    ]) {
      // The arch's center sits just inside the rim, so only its top shows.
      final base = Offset(math.cos(angle), math.sin(angle)) * r * 0.95;
      final rect = Rect.fromCircle(center: base, radius: r * size);
      const sweep = math.pi * 0.95;
      final start = angle - sweep / 2;
      paint
        ..strokeWidth = width * 3.2
        ..color = SunnyColors.solDeep.withValues(alpha: 0.18);
      canvas.drawArc(rect, start, sweep, false, paint);
      paint
        ..strokeWidth = width
        ..color = SunnyColors.sol.withValues(alpha: 0.55);
      canvas.drawArc(rect, start, sweep, false, paint);
      paint
        ..strokeWidth = width * 0.4
        ..color = SunnyColors.corazon.withValues(alpha: 0.6);
      canvas.drawArc(rect, start + 0.15, sweep - 0.3, false, paint);
    }
  }

  void dispose() {
    body?.dispose();
    granules?.dispose();
    glow?.dispose();
    corona?.dispose();
    flares?.dispose();
    body = granules = null;
    glow = corona = flares = null;
    _radius = _dpr = null;
  }
}

class _SunPainter extends CustomPainter {
  _SunPainter(this.clock, this.parts, this.inflow, this.flow)
    : super(repaint: clock);

  final SkyClock clock;
  final _SunParts parts;
  final Inflow inflow;
  final double flow;

  static final _imagePaint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.t;
    final c = size.center(Offset.zero);
    final r = parts.radius;

    // Glow, breathing.
    final breathe = 1 + 0.03 * math.sin(t * 0.8);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(breathe * (0.9 + 0.1 * flow))
      ..drawPicture(parts.glow!)
      ..restore();

    // Light arriving.
    inflow.paint(canvas, size, r, t, flow);

    // Corona: two copies turning against each other.
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(t * 0.045)
      ..drawPicture(parts.corona!)
      ..rotate(-t * 0.085 + 0.4)
      ..scale(0.88 + 0.04 * math.sin(t * 0.6))
      ..drawPicture(parts.corona!)
      ..restore();

    // Flares drift around the rim.
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(t * 0.03)
      ..drawPicture(parts.flares!)
      ..restore();

    // Body, then its granules over it.
    final dst = Rect.fromCircle(center: c, radius: r);
    final body = parts.body!, granules = parts.granules!;
    final src = Rect.fromLTWH(
      0,
      0,
      body.width.toDouble(),
      body.height.toDouble(),
    );
    canvas.drawImageRect(body, src, dst, _imagePaint);
    canvas.drawImageRect(granules, src, dst, _imagePaint);
    _paintMancha(canvas, c, r, t);
  }

  /// La Mancha, as the shader draws it but simpler: foreshortened where it
  /// sits on the sphere, an umbra, a penumbra and the ember breathing.
  static void _paintMancha(Canvas canvas, Offset c, double r, double t) {
    final at = c + const Offset(LaMancha.x, LaMancha.y) * r;
    final mu = math.sqrt(
      math.max(0.05, 1 - LaMancha.x * LaMancha.x - LaMancha.y * LaMancha.y),
    );
    final z = LaMancha.radius * r;
    final breath = 0.55 + 0.45 * math.sin(t * 0.6) * math.sin(t * 0.23 + 1.0);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(math.atan2(LaMancha.y, LaMancha.x))
      ..scale(mu, 1);
    canvas.drawCircle(
      Offset.zero,
      z * 1.1,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          z * 1.1,
          [
            const Color(0xF2080303),
            const Color(0xCC3A1A0C),
            const Color(0x664A2410),
            const Color(0x00000000),
          ],
          const [0.38, 0.5, 0.85, 1],
        ),
    );
    canvas.drawCircle(
      Offset.zero,
      z * 0.4,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          z * 0.4,
          [
            Color.fromRGBO(255, 110, 40, 0.75 * breath),
            Color.fromRGBO(210, 30, 10, 0.35 * breath),
            const Color(0x00D21E0A),
          ],
          const [0, 0.4, 1],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SunPainter old) =>
      old.flow != flow ||
      old.parts != parts ||
      old.clock != clock ||
      old.inflow != inflow;
}
