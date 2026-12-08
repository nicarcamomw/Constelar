import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../state/ambiente_providers.dart';
import '../sky/sky_constellations.dart';
import '../sky/sky_palette.dart';
import '../sky/starfield.dart';
import '../sky/sunny_sky.dart';
import '../sky/celestial.dart';

/// The shell's sky. When the ambiente changes, the new sky opens as a circle
/// from where the switch was touched, with a rim of its light, over the old
/// one. Once it has opened the old sky is removed and stops costing anything.
///
/// Each sky keeps its place in the tree by key, so the one that stays is
/// never rebuilt from scratch, and the circle is only re-clipped (not
/// rebuilt) while it grows. With reduced motion the change is instant.
///
/// What keeps the switch smooth:
/// - both skies' slow parts (still sky, sun rays) are painted a few seconds
///   after launch, so the first switch only draws pictures;
/// - the sky being covered stops moving (its clock off) while it's covered;
/// - the circle is a rounded-rect clip (the cheap kind), and its rim is a
///   ring, not a gradient over the whole circle.
class AmbientBackdrop extends StatefulWidget {
  const AmbientBackdrop({super.key});

  static const duration = Duration(milliseconds: 950);

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AmbientBackdrop.duration,
  );
  late final _reveal = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  Ambiente? _current;
  Ambiente? _leaving;
  Offset? _origin;
  Timer? _warm;

  /// Which change is opening (a quick second switch supersedes the first).
  var _turn = 0;

  /// Both skies' slow parts, painted while nothing else is going on.
  void _prewarm() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    prewarmSunnySky(box.size, dpr);
    prewarmTsukiSky(box.size, dpr, SkyThemeScope.of(context));
    CelestialShaders.load().then((_) => CelestialShaders.warm());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AmbientScope.of(context);
    if (_current == null) {
      _current = next;
      // After launch's own work (Inicio's entrance, the first lists).
      _warm = Timer(const Duration(milliseconds: 2600), _prewarm);
      return;
    }
    if (next == _current) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _current = next;
      _leaving = null;
      return;
    }
    _leaving = _current;
    _current = next;
    _origin = ambienteRevealOrigin.value;
    // The frame the ambiente changes is the heavy one (every tab takes the
    // new colors, Inicio its new content). The circle waits it out, closed,
    // and starts on the next frame: it opens smoothly from its first step
    // instead of jumping over the frames that work took.
    _controller.value = 0;
    final turn = ++_turn;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        if (!mounted || turn != _turn) return;
        _controller.forward(from: 0).whenCompleteOrCancel(() {
          if (mounted && turn == _turn) setState(() => _leaving = null);
        });
      });
    });
  }

  @override
  void dispose() {
    _warm?.cancel();
    _reveal.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final opening = _leaving != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Keyed by ambiente, so each sky keeps its state as it goes from
        // shown to covered; the covered one stands still.
        if (opening)
          TickerMode(
            key: ValueKey(_leaving),
            enabled: false,
            child: _Sky(ambiente: _leaving!),
          ),
        TickerMode(
          key: ValueKey(_current),
          enabled: true,
          child: _Sky(
            ambiente: _current!,
            reveal: opening ? _reveal : null,
            origin: _origin,
          ),
        ),
        // A real constellation, when the sky is held (see Inicio). Keyed:
        // it keeps its state while the skies around it come and go.
        KeyedSubtree(
          key: const ValueKey('constellations'),
          child: ConstellationOverlay(
            accent: AmbientPalette.forAmbiente(_current!).accent,
          ),
        ),
        if (opening)
          IgnorePointer(
            child: CustomPaint(
              painter: _RimPainter(
                _reveal,
                _origin,
                AmbientPalette.forAmbiente(_current!).accent,
              ),
            ),
          ),
      ],
    );
  }
}

/// One sky, the same shape in the tree whether it's opening or not.
class _Sky extends StatelessWidget {
  const _Sky({required this.ambiente, this.reveal, this.origin});

  final Ambiente ambiente;
  final Animation<double>? reveal;
  final Offset? origin;

  @override
  Widget build(BuildContext context) => ClipRRect(
    clipper: reveal == null ? null : _Circle(reveal!, origin),
    // The rim's light covers the edge: no need to smooth it.
    clipBehavior: reveal == null ? Clip.none : Clip.hardEdge,
    child: RepaintBoundary(
      child: Starfield(ambiente: ambiente, parallax: true),
    ),
  );
}

Offset _originIn(Size size, Offset? origin) =>
    origin ?? Offset(size.width / 2, 0);

double _reach(Size size, Offset o) => [
  Offset.zero,
  Offset(size.width, 0),
  Offset(0, size.height),
  Offset(size.width, size.height),
].map((c) => (c - o).distance).reduce(math.max);

/// The opening circle, as a rounded rect: the GPU clips those far more
/// cheaply than a path.
class _Circle extends CustomClipper<RRect> {
  _Circle(this.reveal, this.origin) : super(reclip: reveal);

  final Animation<double> reveal;
  final Offset? origin;

  @override
  RRect getClip(Size size) {
    final o = _originIn(size, origin);
    final r = _reach(size, o) * reveal.value;
    return RRect.fromRectAndRadius(
      Rect.fromCircle(center: o, radius: r),
      Radius.circular(r),
    );
  }

  @override
  bool shouldReclip(_Circle old) =>
      old.reveal != reveal || old.origin != origin;
}

/// A band of the new ambiente's light along the edge of the circle, fading
/// as it reaches the corners.
class _RimPainter extends CustomPainter {
  _RimPainter(this.reveal, this.origin, this.color) : super(repaint: reveal);

  final Animation<double> reveal;
  final Offset? origin;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = reveal.value;
    if (v <= 0 || v >= 1) return;
    final o = _originIn(size, origin);
    final r = _reach(size, o) * v;
    if (r < 1) return;
    const band = 56.0;
    final inner = math.max(0.0, (r - band) / r);
    final fade = math.sin(v * math.pi);
    final width = math.min(band, r);
    // Only the ring is painted: the inside of the circle costs nothing.
    canvas.drawCircle(
      o,
      r - width / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(
          o,
          r,
          [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0.42 * fade),
            Colors.white.withValues(alpha: 0.30 * fade),
          ],
          [inner, 0.985, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.reveal != reveal || old.origin != origin || old.color != color;
}
