import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../state/ambiente_providers.dart';
import '../sky/glow_batch.dart';
import '../sky/sky_constellations.dart';
import '../sky/sky_palette.dart';
import '../sky/starfield.dart';
import '../sky/sunny_sky.dart';
import '../sky/celestial.dart';

/// The shell's sky. When the ambiente changes, the new sky opens as a circle
/// from where the switch was touched, with a rim of its light, over the old
/// one. Once it has opened the old sky is removed and stops costing anything.
/// While the switch is dragged ([ambientePeek]) the other sky opens only as
/// far as the finger has gone; let go into it, it opens on from there.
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
    with TickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AmbientBackdrop.duration,
  );
  late final _reveal = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  /// The circle under a finger (linear, where it is) and on from there.
  late final _peekReveal = AnimationController(vsync: this);

  /// What opens the circle now: [_reveal] for a touch, [_peekReveal] for a
  /// drag.
  late final _shown = ProxyAnimation(_reveal);

  Ambiente? _current;
  Ambiente? _leaving;
  Offset? _origin;

  /// The sky a drag is showing, before it's chosen, and the drag's origin.
  Ambiente? _peeking;
  Offset? _peekOrigin;

  /// A drag let go into its sky: what it says now no longer closes it.
  var _taking = false;

  /// The most of the screen's reach a drag opens: the rest opens once let go.
  static const _peekReach = 0.6;

  @override
  void initState() {
    super.initState();
    ambientePeek.addListener(_onPeek);
  }

  void _onPeek() {
    if (!mounted || _taking) return;
    final peek = ambientePeek.value;
    if (peek == null) {
      if (_peeking == null) return;
      // Let go short of the middle: the other sky closes again.
      _peekReveal
          .animateBack(
            0,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          )
          .whenCompleteOrCancel(() {
            if (mounted && ambientePeek.value == null && !_taking) {
              setState(() => _peeking = null);
            }
          });
      return;
    }
    // A sky already opening, or this one already here: nothing to show.
    if (_leaving != null || peek.to == _current) return;
    if (_peeking != peek.to) {
      setState(() {
        _peeking = peek.to;
        _peekOrigin = peek.origin;
        _shown.parent = _peekReveal;
      });
    }
    _peekReveal.value = peek.progress * _peekReach;
  }

  void _opening(bool on) {
    // Read on a touch, never watched: no frame waits on it.
    ambienteOpening.value = on;
  }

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
      _peeking = null;
      return;
    }
    if (_peeking == next) {
      // A drag let go into it: it opens on from where the finger left it.
      _leaving = _current;
      _current = next;
      _origin = _peekOrigin;
      _peeking = null;
      _taking = true;
      _opening(true);
      final turn = ++_turn;
      _peekReveal
          .animateTo(
            1,
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
          )
          .whenCompleteOrCancel(() {
            if (turn != _turn) return;
            _taking = false;
            _opening(false);
            ambientePeek.value = null;
            if (mounted) setState(() => _leaving = null);
          });
      return;
    }
    _peeking = null;
    _shown.parent = _reveal;
    _leaving = _current;
    _current = next;
    _origin = ambienteRevealOrigin.value;
    // The frame the ambiente changes is the heavy one (every tab takes the
    // new colors, Inicio its new content). The circle waits it out, closed,
    // and starts on the next frame: it opens smoothly from its first step
    // instead of jumping over the frames that work took.
    _controller.value = 0;
    final turn = ++_turn;
    _opening(true);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        if (!mounted || turn != _turn) return;
        _controller.forward(from: 0).whenCompleteOrCancel(() {
          if (turn == _turn) _opening(false);
          if (mounted && turn == _turn) setState(() => _leaving = null);
        });
      });
    });
  }

  @override
  void dispose() {
    _warm?.cancel();
    ambientePeek.removeListener(_onPeek);
    _opening(false);
    _peekReveal.dispose();
    _reveal.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Under a finger the sky that is stays below, still moving (most of
    // it is still in sight), and the other opens over it.
    final under = _leaving ?? (_peeking != null ? _current : null);
    final over = _peeking ?? _current!;
    final origin = _peeking != null ? _peekOrigin : _origin;
    final opening = under != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Keyed by ambiente, so each sky keeps its state as it goes from
        // shown to covered; the covered one stands still.
        if (opening)
          TickerMode(
            key: ValueKey(under),
            enabled: _leaving == null,
            child: _Sky(ambiente: under),
          ),
        TickerMode(
          key: ValueKey(over),
          enabled: true,
          child: _Sky(
            ambiente: over,
            reveal: opening ? _shown : null,
            origin: origin,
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
                _shown,
                origin,
                AmbientPalette.forAmbiente(over).accent,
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

  /// Sparks the rim leaves as it passes: each born at a moment of the
  /// opening, on the rim then, drifting a little and fading. Fixed paths,
  /// one atlas call.
  static const _count = 44;
  static final _sparks = () {
    final rnd = math.Random(17);
    return List.generate(
      _count,
      (_) => (
        angle: rnd.nextDouble() * math.pi * 2,
        born: 0.06 + rnd.nextDouble() * 0.78,
        life: 0.14 + rnd.nextDouble() * 0.16,
        drift: (rnd.nextDouble() - 0.35) * 26,
        size: 0.8 + rnd.nextDouble() * 1.6,
      ),
    );
  }();
  static final _glows = GlowBatch(_count);
  static final _cores = GlowBatch(_count, sprite: () => CoreSprite.image);

  @override
  void paint(Canvas canvas, Size size) {
    final v = reveal.value;
    if (v <= 0 || v >= 1) return;
    final o = _originIn(size, origin);
    final reach = _reach(size, o);
    final r = reach * v;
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

    // The sparks it sheds.
    final rgb = rgbOf(color);
    for (var i = 0; i < _count; i++) {
      final sp = _sparks[i];
      final age = (v - sp.born) / sp.life;
      if (age <= 0 || age >= 1) {
        _glows.set(i, 0, 0, 0, rgb, 0);
        _cores.set(i, 0, 0, 0, 0xFFFFFF, 0);
        continue;
      }
      final dir = Offset(math.cos(sp.angle), math.sin(sp.angle));
      final p = o + dir * (reach * sp.born + sp.drift * age);
      final a = math.sin(age * math.pi) * (1 - age * 0.4);
      _glows.set(i, p.dx, p.dy, sp.size * 7, rgb, 0.5 * a);
      _cores.set(i, p.dx, p.dy, sp.size * 1.4, 0xFFFFFF, 0.9 * a);
    }
    _glows.draw(canvas);
    _cores.draw(canvas);
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.reveal != reveal || old.origin != origin || old.color != color;
}
