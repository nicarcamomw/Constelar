import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OffsetLayer, RenderRepaintBoundary;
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
import '../sky/sky_parallax.dart';
import 'ambiente_warmup.dart';
import '../../navigation/launch_cover.dart';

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

  /// As the whole screen's wave ([AmbientWave]), when it opens alone.
  static const duration = AmbientWave.duration;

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
    curve: AmbientWave.curve,
  );

  /// The circle under a finger (linear, where it is) and on from there.
  late final _peekReveal = AnimationController(vsync: this);

  /// What opens the circle now: [_reveal] for a touch, [_peekReveal] for a
  /// drag.
  late final _shown = ProxyAnimation(_reveal);

  /// One per sky: the one being covered is drawn from a picture of itself,
  /// taken once as the circle starts to open. It stands still under there
  /// anyway, and a picture is one draw instead of the whole sky's again on
  /// every frame of the opening.
  final _snaps = {for (final a in Ambiente.values) a: SnapshotController()};

  /// Every sky drawn live again (at rest, or a sky coming back).
  void _live() {
    for (final c in _snaps.values) {
      c.allowSnapshotting = false;
    }
  }

  Ambiente? _current;
  Ambiente? _leaving;
  Offset? _origin;

  /// The sky a drag is showing, before it's chosen, and the drag's origin.
  Ambiente? _peeking;
  Offset? _peekOrigin;

  /// A drag let go into its sky: what it says now no longer closes it.
  var _taking = false;

  /// The skies built. The other one is built soon after the app opens and
  /// then waits out of sight, still: a switch only shows it, it never makes
  /// a sky (its stars, its clock, its pictures) on its heavy frame.
  final _built = <Ambiente>{};
  VoidCallback? _stopWaiting;

  @override
  void initState() {
    super.initState();
    ambientePeek.addListener(_onPeek);
    ambienteWave.addListener(_onWave);
    _stopWaiting = whenWarm(() {
      _stopWaiting = null;
      if (mounted) setState(() => _built.addAll(Ambiente.values));
    }, delay: const Duration(milliseconds: 400));
  }

  /// The wave done: a drag let go under it is over too.
  void _onWave() {
    if (ambienteWave.value == null && _leaving == null) _taking = false;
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
    SkyParallax.busyFor(const Duration(milliseconds: 120));
    _peekReveal.value = peek.progress * ambientePeekReach;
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
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) {
      // Not laid out yet (the app came up behind another, or with the
      // screen off): tried again shortly. Given up, nothing was warmed and
      // the first switch froze for a fifth of a second, however long later.
      _warm = Timer(const Duration(seconds: 1), _prewarm);
      return;
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    prewarmSunnySky(box.size, dpr);
    prewarmTsukiSky(box.size, dpr, SkyThemeScope.of(context));
    CelestialShaders.load().then((_) {
      CelestialShaders.warm();
      if (mounted) {
        context.findAncestorStateOfType<_AmbientScreenState>()?._warm();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AmbientScope.of(context);
    if (_current == null) {
      _current = next;
      // Under the launch screen as the app starts; else after launch's own
      // work (Inicio's entrance, the first lists).
      if (LaunchCover.up) {
        LaunchCover.during(0, _prewarm, otherwise: Duration.zero);
      } else {
        _warm = Timer(const Duration(milliseconds: 2600), _prewarm);
      }
      return;
    }
    if (next == _current) return;
    // The whole screen's wave covers the change ([AmbientWave]): under it
    // the sky simply is the new one, at once. So too with reduced motion.
    if (MediaQuery.disableAnimationsOf(context) || ambienteWave.value != null) {
      ++_turn;
      _current = next;
      _leaving = null;
      // A drag let go: what its release says no longer closes anything,
      // until the wave is done.
      if (_peeking != null) _taking = ambienteWave.value != null;
      _peeking = null;
      _peekReveal.value = 0;
      _shown.parent = _reveal;
      _live();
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
      // The sky let go of stands still from here: its picture, after this
      // frame.
      final covered = _leaving!;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && turn == _turn && _leaving == covered) {
          _snaps[covered]!.allowSnapshotting = true;
        }
      });
      SkyParallax.busyFor(const Duration(milliseconds: 700));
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
            _live();
            if (mounted) setState(() => _leaving = null);
          });
      return;
    }
    _peeking = null;
    _shown.parent = _reveal;
    _leaving = _current;
    _current = next;
    // Coming back mid-opening: that sky is drawn live again at once.
    _snaps[next]!.allowSnapshotting = false;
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
        // After the heavy frame, the covered sky's picture: one frame's
        // work, then nothing more until it's gone.
        final leaving = _leaving;
        if (leaving != null) _snaps[leaving]!.allowSnapshotting = true;
        SkyParallax.busyFor(AmbientBackdrop.duration);
        _controller.forward(from: 0).whenCompleteOrCancel(() {
          if (turn == _turn) _opening(false);
          if (mounted && turn == _turn) {
            _live();
            setState(() => _leaving = null);
          }
        });
      });
    });
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    _warm?.cancel();
    ambientePeek.removeListener(_onPeek);
    ambienteWave.removeListener(_onWave);
    _opening(false);
    _peekReveal.dispose();
    for (final c in _snaps.values) {
      c.dispose();
    }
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
    _built
      ..add(over)
      ..addAll([?under]);
    // Keyed by ambiente and always the same shape, so each sky keeps its
    // state as it goes from waiting to covered to shown: the covered one
    // stands still, the one waiting isn't drawn and doesn't move.
    Widget sky(Ambiente a, {required bool shown, required bool moving}) =>
        TickerMode(
          key: ValueKey(a),
          enabled: moving,
          child: Offstage(
            offstage: !shown,
            child: _Sky(
              ambiente: a,
              snap: _snaps[a]!,
              reveal: a == over && opening ? _shown : null,
              origin: a == over ? origin : null,
            ),
          ),
        );
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final a in Ambiente.values)
          if (a != over && a != under && _built.contains(a))
            sky(a, shown: false, moving: false),
        if (opening) sky(under, shown: true, moving: _leaving == null),
        sky(over, shown: true, moving: true),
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
              foregroundPainter: _CrossingPainter(
                _shown,
                origin,
                from: AmbientPalette.forAmbiente(under).accent,
                to: AmbientPalette.forAmbiente(over).accent,
                mirror: over == Ambiente.sunny,
              ),
            ),
          ),
      ],
    );
  }
}

/// The whole screen, as the wave over it ([AmbientWave]) takes it: a
/// picture of what was last shown, taken in one call as the ambiente is
/// about to change (it reads the frame already drawn, nothing is drawn
/// again for it but the picture itself).
class AmbientScreen extends StatefulWidget {
  const AmbientScreen({super.key, required this.child});
  final Widget child;

  @override
  State<AmbientScreen> createState() => _AmbientScreenState();
}

class _AmbientScreenState extends State<AmbientScreen> {
  final _boundary = GlobalKey();

  ui.Image? _take() {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) return null;
    final box = _boundary.currentContext?.findRenderObject();
    if (box is! _ScreenBoundary) return null;
    return box.lastFrame(MediaQuery.devicePixelRatioOf(context));
  }

  /// What a change does with the screen, done once, small and out of sight:
  /// its picture taken, and that picture drawn with the wave's hole in it.
  /// The GPU makes ready what it draws with the first time it needs it, and
  /// taking the screen off the screen is a first time for all of it at once:
  /// left for the first change, that froze it for 60 ms.
  void _warm() {
    final box = _boundary.currentContext?.findRenderObject();
    if (box is! _ScreenBoundary) return;
    final shot = box.lastFrame(0.25);
    if (shot == null) return;
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(const Rect.fromLTWH(0, 0, 32, 32))
        ..addOval(const Rect.fromLTWH(8, 8, 16, 16)),
      Paint()
        ..shader = ui.ImageShader(
          shot,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
          filterQuality: FilterQuality.none,
        ),
    );
    final picture = recorder.endRecording();
    picture
        .toImage(32, 32)
        .then((image) => image.dispose(), onError: (_) {})
        .whenComplete(() {
          picture.dispose();
          shot.dispose();
        });
  }

  @override
  void initState() {
    super.initState();
    ambienteSnapshot = _take;
  }

  @override
  void dispose() {
    if (ambienteSnapshot == _take) ambienteSnapshot = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _Screen(key: _boundary, child: widget.child);
}

class _Screen extends SingleChildRenderObjectWidget {
  const _Screen({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _ScreenBoundary();
}

class _ScreenBoundary extends RenderRepaintBoundary {
  /// The frame last drawn, as a picture; null before the first.
  ui.Image? lastFrame(double pixelRatio) {
    final drawn = layer;
    if (drawn is! OffsetLayer || !hasSize || size.isEmpty) return null;
    try {
      return drawn.toImageSync(Offset.zero & size, pixelRatio: pixelRatio);
    } catch (_) {
      // Then the skies open on their own, as they always could.
      return null;
    }
  }
}

/// The ambiente changing over the whole screen: the screen as it was
/// ([AmbienteWave.shot]) lies over the new one, and a circle opening from
/// where the switch was touched wipes it away, a rim of the new light on
/// its edge and a few stars crossing it. Sky, cards, header and bar all
/// change inside the circle together, never ahead of it.
///
/// The old screen gives way as water does ahead of a ripple: next to the
/// rim it's pushed outward a few points, less and less further out.
///
/// What keeps it smooth: the old screen is one picture (a single draw, a
/// mesh with a round hole), the new one lives under it as it would
/// anyway, and the frame the ambiente changes (the heavy one) is hidden
/// whole under the picture: the circle starts on the frame after it.
class AmbientWave extends StatefulWidget {
  const AmbientWave({super.key});

  /// How long the circle takes to open from a touch.
  static const duration = Duration(milliseconds: 800);

  /// Off on the first frames (the touch answered at once), then crossing
  /// the screen at a pace the eye can follow, and easing into the corners.
  /// Quicker off the mark, half the screen had changed in the first eighth
  /// of a second and the rest crept.
  static const curve = Cubic(0.3, 0.4, 0.45, 1);

  @override
  State<AmbientWave> createState() => _AmbientWaveState();
}

class _AmbientWaveState extends State<AmbientWave>
    with SingleTickerProviderStateMixin {
  late final _open = AnimationController(vsync: this);

  AmbienteWave? _wave;
  Paint? _paint;
  Ambiente? _now, _from;
  var _gen = 0;

  @override
  void initState() {
    super.initState();
    ambienteWave.addListener(_onWave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _now = AmbientScope.of(context);
  }

  void _onWave() {
    final wave = ambienteWave.value;
    if (!mounted || wave == null || identical(wave.shot, _wave?.shot)) return;
    final gen = ++_gen;
    final ratio = 1 / MediaQuery.devicePixelRatioOf(context);
    setState(() {
      _wave = wave;
      // Still the old one: the change comes on the next frame.
      _from = _now;
      _paint = Paint()
        ..shader = ui.ImageShader(
          wave.shot,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.diagonal3Values(ratio, ratio, 1).storage,
          // Bent at the rim, its points fall between pixels.
          filterQuality: FilterQuality.low,
        );
      _open.value = wave.from;
    });
    ambienteOpening.value = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        if (!mounted || gen != _gen) return;
        final held = wave.from > 0;
        final time =
            (held ? const Duration(milliseconds: 650) : AmbientWave.duration) *
            (1 - wave.from);
        SkyParallax.busyFor(time);
        _open
            .animateTo(
              1,
              duration: time,
              curve: held ? Curves.easeOutCubic : AmbientWave.curve,
            )
            .whenCompleteOrCancel(() {
              if (mounted && gen == _gen) _done(wave);
            });
      });
    });
  }

  void _done(AmbienteWave wave) {
    _end(wave);
    setState(() {
      _wave = null;
      _paint = null;
    });
  }

  /// The wave over: what it held let go of.
  void _end(AmbienteWave wave) {
    ambienteOpening.value = false;
    // A drag let go into it is over with it.
    ambientePeek.value = null;
    if (identical(ambienteWave.value?.shot, wave.shot)) {
      ambienteWave.value = null;
    }
    wave.shot.dispose();
  }

  @override
  void dispose() {
    ambienteWave.removeListener(_onWave);
    final wave = _wave;
    if (wave != null) _end(wave);
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wave = _wave, paint = _paint;
    if (wave == null || paint == null) return const SizedBox.shrink();
    final to = AmbientScope.of(context);
    final from = _from ?? to;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ShotPainter(_open, wave.origin, paint, wave.from),
          foregroundPainter: _CrossingPainter(
            _open,
            wave.origin,
            from: AmbientPalette.forAmbiente(from).accent,
            to: AmbientPalette.forAmbiente(to).accent,
            mirror: to == Ambiente.sunny,
            after: wave.from,
          ),
          child: CustomPaint(
            size: Size.infinite,
            painter: _RimPainter(
              _open,
              wave.origin,
              AmbientPalette.forAmbiente(to).accent,
              after: wave.from,
            ),
          ),
        ),
      ),
    );
  }
}

/// The old screen with the circle's hole in it, pushed outward next to the
/// rim: one draw, a mesh of rings from the rim to past the corners, whose
/// points say which part of the picture lands on them.
class _ShotPainter extends CustomPainter {
  _ShotPainter(this.open, this.origin, this.shot, this.from)
    : super(repaint: open);

  final Animation<double> open;
  final Offset? origin;
  final Paint shot;

  /// Where the opening starts (0, or where a drag was let go): the push
  /// grows from there, under the finger there was none.
  final double from;

  /// How far ahead of the rim the push reaches, and how strong it is at it.
  static const _ahead = 84.0, _push = 20.0;

  /// The rings' places between the rim and [_ahead]; one more closes the
  /// mesh past the corners.
  static const _rings = [0.0, 0.1, 0.22, 0.36, 0.54, 0.76, 1.0];
  static const _around = 96;
  static final _ways = [
    for (var i = 0; i < _around; i++) Offset.fromDirection(i * _step),
  ];
  static const _step = 2 * math.pi / _around;

  // Filled again on each frame, made once.
  static final _at = Float32List((_rings.length + 1) * _around * 2);
  static final _cut = Float32List(_at.length);
  static final _white = Int32List(_at.length ~/ 2)
    ..fillRange(0, _at.length ~/ 2, 0xFFFFFFFF);
  static final _order = () {
    final order = Uint16List(_rings.length * _around * 6);
    var k = 0;
    for (var ring = 0; ring < _rings.length; ring++) {
      for (var i = 0; i < _around; i++) {
        final a = ring * _around + i, b = ring * _around + (i + 1) % _around;
        for (final v in [a, b, a + _around, b, b + _around, a + _around]) {
          order[k++] = v;
        }
      }
    }
    return order;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final v = open.value;
    if (v >= 1) return;
    final o = _originIn(size, origin);
    final reach = _reach(size, o);
    final r = reach * v;
    // Whole until it sets off, also from a drag let go: the picture is what
    // was there under the finger, its circle in it, and under it the new
    // screen may not be drawn yet (seen through the hole, it blinked empty).
    if (v <= from || r < 0.5) {
      canvas.drawRect(Offset.zero & size, shot);
      return;
    }
    final push = math.min(
      r * 0.4,
      _push *
          ((v - from) * 8).clamp(0.0, 1.0) *
          math.pow(1 - v, 0.7).toDouble(),
    );
    var k = 0;
    void ring(double out, double taken) {
      for (final way in _ways) {
        _at[k] = o.dx + way.dx * out;
        _cut[k++] = o.dx + way.dx * taken;
        _at[k] = o.dy + way.dy * out;
        _cut[k++] = o.dy + way.dy * taken;
      }
    }

    for (final f in _rings) {
      final out = r + _ahead * f;
      ring(out, out - push * (1 - f) * (1 - f));
    }
    // Past the corners, also where its sides cut inside its points.
    final far = math.max(reach, r + _ahead) * 1.01 + 2;
    ring(far, far);
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      textureCoordinates: _cut,
      colors: _white,
      indices: _order,
    );
    canvas.drawVertices(mesh, BlendMode.modulate, shot);
    mesh.dispose();
  }

  @override
  bool shouldRepaint(_ShotPainter old) =>
      old.open != open ||
      old.origin != origin ||
      old.shot != shot ||
      old.from != from;
}

/// One sky, the same shape in the tree whether it's opening or not.
class _Sky extends StatelessWidget {
  const _Sky({
    required this.ambiente,
    required this.snap,
    this.reveal,
    this.origin,
  });

  final Ambiente ambiente;
  final SnapshotController snap;
  final Animation<double>? reveal;
  final Offset? origin;

  @override
  Widget build(BuildContext context) => ClipRRect(
    clipper: reveal == null ? null : _Circle(reveal!, origin),
    // The rim's light covers the edge: no need to smooth it.
    clipBehavior: reveal == null ? Clip.none : Clip.hardEdge,
    child: SnapshotWidget(
      controller: snap,
      child: RepaintBoundary(
        child: Starfield(ambiente: ambiente, parallax: true),
      ),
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

/// The circle's edge: a fine bright line of the new ambiente's light, its
/// glow short ahead of it and long behind, and a few small sparks it leaves
/// as it passes. Not an even hoop: the light gathers in crests here and
/// there along it, which slide round as it opens, as on a real wave.
class _RimPainter extends CustomPainter {
  _RimPainter(this.reveal, this.origin, this.color, {this.after = 0})
    : super(repaint: reveal);

  final Animation<double> reveal;
  final Offset? origin;
  final Color color;

  /// Nothing up to here: it's in the picture of the screen still ([_ShotPainter]).
  final double after;

  /// Sparks the rim leaves as it passes: each born at a moment of the
  /// opening, on the rim then, drifting a little and fading. Fixed paths,
  /// one atlas call.
  static const _count = 28;
  static final _sparks = () {
    final rnd = math.Random(17);
    return List.generate(
      _count,
      (_) => (
        angle: rnd.nextDouble() * math.pi * 2,
        born: 0.06 + rnd.nextDouble() * 0.74,
        life: 0.12 + rnd.nextDouble() * 0.14,
        drift: (rnd.nextDouble() - 0.35) * 22,
        size: 0.6 + rnd.nextDouble() * 1.0,
      ),
    );
  }();
  static final _glows = GlowBatch(_count);
  static final _cores = GlowBatch(_count, sprite: () => CoreSprite.image);

  /// How far the glow reaches ahead of the line and behind it.
  static const _ahead = 20.0, _behind = 72.0;

  /// The light along the line: crests and lulls, by fraction of a turn.
  /// Ends as it starts, so there's no seam.
  static const _along = [
    0.0,
    0.07,
    0.15,
    0.24,
    0.33,
    0.45,
    0.55,
    0.64,
    0.74,
    0.86,
    1.0,
  ];
  static const _light = [
    1.0,
    0.45,
    0.85,
    0.35,
    0.95,
    0.4,
    0.8,
    0.45,
    1.0,
    0.35,
    1.0,
  ];
  static final _crests = GlowBatch(_along.length ~/ 2);

  /// How far round the crests slide while it opens, in radians.
  static const _slide = 0.7;

  static final _glow = Paint()
    ..style = PaintingStyle.stroke
    ..blendMode = BlendMode.plus;
  static final _line = Paint()
    ..style = PaintingStyle.stroke
    ..blendMode = BlendMode.plus;

  @override
  void paint(Canvas canvas, Size size) {
    final v = reveal.value;
    if (v <= after || v >= 1) return;
    final o = _originIn(size, origin);
    final reach = _reach(size, o);
    final r = reach * v;
    if (r < 1) return;
    // Full soon after it starts, gone by the corners.
    final fade = math.min(1.0, v * 6) * math.pow(1 - v, 0.6).toDouble();
    final outer = r + _ahead, inner = math.max(0.0, r - _behind);
    // Only the ring is painted: the inside of the circle costs nothing.
    canvas.drawCircle(
      o,
      (outer + inner) / 2,
      _glow
        ..strokeWidth = outer - inner
        ..shader = ui.Gradient.radial(
          o,
          outer,
          [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0.05 * fade),
            color.withValues(alpha: 0.26 * fade),
            color.withValues(alpha: 0.07 * fade),
            color.withValues(alpha: 0),
          ],
          [
            inner / outer,
            (inner + (r - inner) * 0.6) / outer,
            r / outer,
            (r + _ahead * 0.4) / outer,
            1,
          ],
        ),
    );
    final turned = _slide * v;
    final rgb = rgbOf(color);
    // The crests' own light, wider as the circle grows.
    final wide = math.min(r * 0.6, 84.0);
    for (var i = 0; i < _crests.length; i++) {
      final at =
          o + Offset.fromDirection(_along[i * 2] * 2 * math.pi + turned, r);
      _crests.set(i, at.dx, at.dy, wide, rgb, 0.24 * _light[i * 2] * fade);
    }
    _crests.draw(canvas);
    final bright = Color.lerp(color, Colors.white, 0.55)!;
    final turn = _about(o, turned);
    for (final (width, tint, alpha) in [
      (3.0, color, 0.4),
      (1.2, bright, 1.0),
    ]) {
      canvas.drawCircle(
        o,
        r,
        _line
          ..strokeWidth = width
          ..shader = ui.Gradient.sweep(
            o,
            [for (final l in _light) tint.withValues(alpha: alpha * l * fade)],
            _along,
            TileMode.clamp,
            0,
            2 * math.pi,
            turn,
          ),
      );
    }

    // The sparks it sheds.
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
      _glows.set(i, p.dx, p.dy, sp.size * 5, rgb, 0.4 * a);
      _cores.set(i, p.dx, p.dy, sp.size * 1.2, 0xFFFFFF, 0.85 * a);
    }
    _glows.draw(canvas);
    _cores.draw(canvas);
  }

  /// Turned by [angle] about [o].
  static Float64List _about(Offset o, double angle) {
    final c = math.cos(angle), s = math.sin(angle);
    return Float64List(16)
      ..[0] = c
      ..[1] = s
      ..[4] = -s
      ..[5] = c
      ..[10] = 1
      ..[12] = o.dx - c * o.dx + s * o.dy
      ..[13] = o.dy - s * o.dx - c * o.dy
      ..[15] = 1;
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.reveal != reveal ||
      old.origin != origin ||
      old.color != color ||
      old.after != after;
}

/// A few stars of the sky going away crossing into the one opening: each
/// sets off from out in the old sky toward where the switch was touched, in
/// the old light, meets the rim coming the other way and goes through it,
/// taking the new light with a spark as it crosses. Inside it slows, glints
/// once and settles into its new sky, fading as the opening ends.
///
/// To Sunny the paths are mirrored, so each way has its own. Fixed paths,
/// three atlas calls and one mesh for the trails, no buffer made on a
/// frame.
class _CrossingPainter extends CustomPainter {
  _CrossingPainter(
    this.reveal,
    this.origin, {
    required this.from,
    required this.to,
    required this.mirror,
    this.after = 0,
  }) : super(repaint: reveal);

  /// As [_RimPainter.after].
  final double after;

  final Animation<double> reveal;
  final Offset? origin;
  final Color from, to;
  final bool mirror;

  /// Each star's way out from the origin (radians, 0 to the right, down
  /// positive), how far toward the screen's edge it sets off, when in the
  /// opening it leaves, and how much its path bows.
  static const _stars = [
    (angle: -2.3, out: 0.88, leaves: 0.03, bow: 0.16),
    (angle: -0.62, out: 0.82, leaves: 0.11, bow: -0.13),
    (angle: 1.95, out: 0.84, leaves: 0.19, bow: 0.11),
  ];

  /// How much of the opening a star takes to arrive.
  static const _travel = 0.5;

  /// How much nearer the origin it comes to rest.
  static const _comes = 0.6;

  /// It's gone by here, a touch before the old sky is.
  static const _gone = 0.97;

  /// Steps of each star's trail.
  static const _tail = 12;

  static final _glows = GlowBatch(_stars.length);

  /// The trails, each a ribbon of five points across at every step: lit
  /// along its middle, nothing at its sides. In one piece: drawn as lines
  /// end to end, their light added up where they met, and a trail read as a
  /// string of beads.
  static const _across = [-1.0, -0.28, 0.0, 0.28, 1.0];
  static const _lit = [0.0, 0.26, 1.0, 0.26, 0.0];
  static const _points = (_tail + 1) * 5;
  static final _ribbon = Float32List(_stars.length * _points * 2);
  static final _shades = Int32List(_stars.length * _points);
  static final _order = () {
    final order = <int>[];
    for (var s = 0; s < _stars.length; s++) {
      for (var j = 0; j < _tail; j++) {
        for (var c = 0; c < 4; c++) {
          final a = s * _points + j * 5 + c;
          order.addAll([a, a + 1, a + 5, a + 1, a + 6, a + 5]);
        }
      }
    }
    return Uint16List.fromList(order);
  }();
  static final _trail = Paint()..blendMode = BlendMode.plus;
  static final _cores = GlowBatch(
    _stars.length,
    sprite: () => CoreSprite.image,
  );
  static final _glints = GlowBatch(
    _stars.length,
    sprite: () => StarSprite.image,
  );

  /// How far from [o] along [dir] the screen ends.
  static double _toEdge(Size size, Offset o, Offset dir) {
    var t = double.infinity;
    if (dir.dx > 0) t = math.min(t, (size.width - o.dx) / dir.dx);
    if (dir.dx < 0) t = math.min(t, -o.dx / dir.dx);
    if (dir.dy > 0) t = math.min(t, (size.height - o.dy) / dir.dy);
    if (dir.dy < 0) t = math.min(t, -o.dy / dir.dy);
    return math.max(0, t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final v = reveal.value;
    if (v <= after || v >= 1) return;
    final o = _originIn(size, origin);
    final reach = _reach(size, o);
    // The rim, where the old sky ends.
    final rim = reach * v;
    final fromRgb = rgbOf(from), toRgb = rgbOf(to);

    /// 0 out in the old sky, 1 in the new; between, crossing the rim.
    double inside(Offset p) =>
        ((rim - (p - o).distance) / 14 + 0.5).clamp(0.0, 1.0);
    int lightAt(double k) => k <= 0
        ? fromRgb
        : k >= 1
        ? toRgb
        : rgbOf(Color.lerp(from, to, k)!);

    var trailing = false;
    for (var i = 0; i < _stars.length; i++) {
      final s = _stars[i];
      final angle = mirror ? math.pi - s.angle : s.angle;
      var dir = Offset(math.cos(angle), math.sin(angle));
      var room = _toEdge(size, o, dir);
      // Touched near an edge: that way there's no sky to come from.
      if (room < reach * 0.3) {
        dir = Offset(dir.dx, -dir.dy);
        room = _toEdge(size, o, dir);
      }
      final side = Offset(-dir.dy, dir.dx) * (mirror ? -s.bow : s.bow);
      final start = room * s.out;

      Offset at(double u) {
        final e = 1 - (1 - u) * (1 - u);
        return o +
            dir * (start * (1 - _comes * e)) +
            side * (start * math.sin(math.pi * e));
      }

      final u = ((v - s.leaves) / _travel).clamp(0.0, 1.0);
      final landed = s.leaves + _travel;
      // After it arrives: 0 to 1 as it settles and fades.
      final rest = ((v - landed) / (_gone - landed)).clamp(0.0, 1.0);
      final shown = v <= s.leaves
          ? 0.0
          : math.min(1.0, u / 0.1) * math.pow(1 - rest, 1.6).toDouble();

      final head = at(u);
      final k = inside(head);
      // Bright as it goes through the rim.
      final spark = math.sin(math.pi * k);
      _glows.set(
        i,
        head.dx,
        head.dy,
        11 + 16 * spark,
        lightAt(k),
        shown * (0.7 + 0.3 * spark),
      );
      // Its trail, a soft band with a fine line in it, thinning away from
      // the star; it draws in as the star slows and is gone once it's still.
      final moving = math.min(1.0, shown * (1 - u) * 1.4);
      trailing |= moving > 0.01;
      var prev = head, over = side;
      for (var j = 0; j <= _tail; j++) {
        final p = at(math.max(0, u - j * 0.019));
        final way = prev - p;
        // Standing still: across, as at the step before.
        if (way.distance > 0.01) {
          over = Offset(-way.dy, way.dx) / way.distance;
        } else if (j == 0) {
          final next = at(math.max(0, u - 0.019)) - p;
          over = next.distance > 0.01
              ? Offset(next.dy, -next.dx) / next.distance
              : Offset.zero;
        }
        final fall = 1 - j / _tail;
        final half = 3.4 * fall + 0.4;
        final rgb = lightAt(inside(p));
        final a = 0.95 * moving * math.pow(fall, 1.4).toDouble();
        for (var c = 0; c < 5; c++) {
          final n = i * _points + j * 5 + c;
          _ribbon[n * 2] = p.dx + over.dx * half * _across[c];
          _ribbon[n * 2 + 1] = p.dy + over.dy * half * _across[c];
          _shades[n] = ((a * _lit[c] * 255).round() << 24) | rgb;
        }
        prev = p;
      }
      final core = Color.lerp(
        Color(0xFF000000 | lightAt(k)),
        Colors.white,
        0.6,
      )!;
      _cores.set(i, head.dx, head.dy, 2.4, rgbOf(core), shown);
      // One glint as it comes to rest.
      final glint = math.sin(math.pi * math.min(1.0, rest * 1.8));
      _glints.set(i, head.dx, head.dy, 22 * glint, toRgb, 0.85 * glint * shown);
    }
    if (trailing) {
      final mesh = ui.Vertices.raw(
        VertexMode.triangles,
        _ribbon,
        colors: _shades,
        indices: _order,
      );
      canvas.drawVertices(mesh, BlendMode.dst, _trail);
      mesh.dispose();
    }
    _glows.draw(canvas);
    _glints.draw(canvas);
    _cores.draw(canvas);
  }

  @override
  bool shouldRepaint(_CrossingPainter old) =>
      old.reveal != reveal ||
      old.origin != origin ||
      old.from != from ||
      old.to != to ||
      old.mirror != mirror ||
      old.after != after;
}
