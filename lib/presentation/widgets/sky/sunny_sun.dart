import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../core/theme/tokens.dart';
import 'glow_batch.dart';
import 'sky_clock.dart';

/// Sunny, the solar planet: a sun with a turning corona, slow granules on
/// its face and the light of every watched world spiralling into it.
///
/// What's costly is made once per size and screen density: the body and its
/// granules are rasterized to images (their blur is baked in), the glow and
/// corona are recorded pictures. Each frame only turns and scales them, and
/// the particles are one atlas call.
class SunnySun extends StatefulWidget {
  const SunnySun({super.key, this.size = 160, this.flow = 1});

  final double size;

  /// 0..1: how strong the stream of light is.
  final double flow;

  @override
  State<SunnySun> createState() => _SunnySunState();
}

class _SunnySunState extends State<SunnySun>
    with SingleTickerProviderStateMixin {
  late final SkyClock _clock = SkyClock(this);
  final _parts = _SunParts();
  final _stream = _Stream.generate();

  @override
  void dispose() {
    _clock.dispose();
    _parts.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clock.still = MediaQuery.disableAnimationsOf(context);
    _parts.ensure(widget.size / 2, MediaQuery.devicePixelRatioOf(context));
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size * 2.2,
        child: CustomPaint(
          painter: _SunPainter(_clock, _parts, _stream, widget.flow),
        ),
      ),
    );
  }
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
            SunnyColors.corazon.withValues(alpha: 0.55),
            SunnyColors.sol.withValues(alpha: 0.22),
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

/// The light of watched worlds, spiralling in.
class _Stream {
  _Stream(this.angle, this.speed, this.offset, this.size, this.spin, this.rgb)
    : batch = GlowBatch(angle.length);

  final List<double> angle, speed, offset, size, spin;
  final List<int> rgb;
  final GlowBatch batch;

  factory _Stream.generate([int count = 44]) {
    final rnd = math.Random(41);
    final hues = [
      rgbOf(SunnyColors.sol),
      rgbOf(SunnyColors.corazon),
      rgbOf(SunnyColors.alba),
    ];
    List<double> list(double Function() f) => List.generate(count, (_) => f());
    return _Stream(
      list(() => rnd.nextDouble() * math.pi * 2),
      list(() => 0.09 + rnd.nextDouble() * 0.16),
      list(rnd.nextDouble),
      list(() => 0.9 + rnd.nextDouble() * 1.7),
      list(() => (rnd.nextDouble() - 0.5) * 1.4),
      List.generate(count, (_) {
        final h = rnd.nextDouble();
        return hues[h < 0.6 ? 0 : (h < 0.85 ? 1 : 2)];
      }),
    );
  }
}

class _SunPainter extends CustomPainter {
  _SunPainter(this.clock, this.parts, this.stream, this.flow)
    : super(repaint: clock);

  final SkyClock clock;
  final _SunParts parts;
  final _Stream stream;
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
    final s = stream;
    final maxR = size.width / 2;
    for (var i = 0; i < s.batch.length; i++) {
      final k = (t * s.speed[i] + s.offset[i]) % 1.0;
      final dist = r * 1.08 + (maxR - r * 1.08) * (1 - k);
      final a = s.angle[i] + s.spin[i] * k * 2;
      final alpha = math.sin(k * math.pi) * (0.35 + 0.65 * flow);
      s.batch.set(
        i,
        c.dx + math.cos(a) * dist,
        c.dy + math.sin(a) * dist,
        s.size[i] * (1.3 - k * 0.6) * 3.2,
        s.rgb[i],
        alpha,
      );
    }
    s.batch.draw(canvas);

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

    // Body, then its granules turning slowly over it.
    final dst = Rect.fromCircle(center: c, radius: r);
    final body = parts.body!, granules = parts.granules!;
    final src = Rect.fromLTWH(
      0,
      0,
      body.width.toDouble(),
      body.height.toDouble(),
    );
    canvas.drawImageRect(body, src, dst, _imagePaint);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(t * 0.02)
      ..translate(-c.dx, -c.dy)
      ..drawImageRect(granules, src, dst, _imagePaint)
      ..restore();
  }

  @override
  bool shouldRepaint(_SunPainter old) =>
      old.flow != flow ||
      old.parts != parts ||
      old.clock != clock ||
      old.stream != stream;
}
