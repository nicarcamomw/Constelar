import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        ClipRRectLayer,
        LayerHandle,
        OffsetLayer,
        PipelineOwner,
        RenderProxyBox,
        RenderRepaintBoundary;
import 'package:flutter/scheduler.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../perf/lab.dart';
import '../../state/ambiente_providers.dart';
import '../sky/glow_batch.dart';
import '../sky/sky_clock.dart';
import '../sky/sky_constellations.dart';
import '../sky/sky_palette.dart';
import '../sky/starfield.dart';
import '../sky/sunny_sky.dart';
import '../sky/celestial.dart';
import '../sky/sky_parallax.dart';
import 'ambient_tide.dart';
import 'ambiente_warmup.dart';
import 'liquid_wave.dart';
import 'world_rehearsal.dart';
import '../../navigation/launch_cover.dart';
import '../../navigation/steady_controller.dart';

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
      if (!mounted) return;
      setState(() => _built.addAll(Ambiente.values));
      TsukiTonight.turns.addListener(_relight);
      SunnyHour.turns.addListener(_relight);
    }, delay: const Duration(milliseconds: 400));
  }

  Timer? _light;

  /// The real sky has moved on: the one waiting out of sight is painted
  /// again now, while nothing moves, not on the switch's first frame.
  void _relight() {
    _light?.cancel();
    _light = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return;
      if (!SkyClock.quiet || SkyParallax.moving || _leaving != null) {
        _relight();
        return;
      }
      final dpr = MediaQuery.devicePixelRatioOf(context);
      switch (_current) {
        case Ambiente.sunny:
          prewarmTsukiSky(box.size, dpr, SkyThemeScope.of(context));
        case Ambiente.tsuki:
          prewarmSunnySky(box.size, dpr);
        case null:
          break;
      }
    });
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
    _light?.cancel();
    TsukiTonight.turns.removeListener(_relight);
    SunnyHour.turns.removeListener(_relight);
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
          child: WorldSide(
            // While one opens over the other, both.
            shown: shown,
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
            child: CustomPaint(painter: _RimPainter(_shown, origin, over)),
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
    final shader = ui.ImageShader(
      shot,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.none,
    );
    Canvas(recorder).drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(const Rect.fromLTWH(0, 0, 32, 32))
        ..addOval(const Rect.fromLTWH(8, 8, 16, 16)),
      Paint()..shader = shader,
    );
    final picture = recorder.endRecording();
    picture
        .toImage(32, 32)
        .then((image) => image.dispose(), onError: (_) {})
        .whenComplete(() {
          picture.dispose();
          shader.dispose();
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
  Widget build(BuildContext context) => _Revealed(
    child: _Screen(key: _boundary, child: widget.child),
  );
}

/// How far the wave has opened over the new screen, while it opens; null
/// at rest, and until it sets off. [past] is how much further than its
/// circle the new screen may be seen.
final _hole = ValueNotifier<({Offset? origin, double v, double past})?>(null);

/// Where the edge of the wave is now, on the screen: for what it lights as
/// it goes by. Null when there's none.
final waveFront = ValueNotifier<({Offset origin, double radius})?>(null);

/// The new screen under the wave, drawn only inside the circle: the rest of
/// it lies under the picture of the old one, and drawing that too was most
/// of what each frame of a wave cost (measured on a phone: 11 ms of the 8.3
/// a screen of 120 has). Until the wave sets off it's drawn whole, so what
/// it needs made ready is made ready out of sight.
class _Revealed extends SingleChildRenderObjectWidget {
  const _Revealed({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRevealed();
}

class _RenderRevealed extends RenderProxyBox {
  final _clip = LayerHandle<ClipRRectLayer>();

  // Apart from what's around: a frame of the wave only cuts it anew.
  @override
  bool get isRepaintBoundary => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _hole.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _hole.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final hole = _hole.value;
    if (hole == null || Lab.uncut) {
      _clip.layer = null;
      return super.paint(context, offset);
    }
    final o = _originIn(size, hole.origin);
    final r = _reach(size, o) * hole.v + hole.past;
    _clip.layer = context.pushClipRRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      RRect.fromRectAndRadius(
        Rect.fromCircle(center: o, radius: r),
        Radius.circular(r),
      ),
      super.paint,
      clipBehavior: Clip.hardEdge,
      oldLayer: _clip.layer,
    );
  }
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
  late final _open = SteadyController.long(vsync: this);

  AmbienteWave? _wave;
  Paint? _paint;

  /// Drawn as a liquid: settled as it sets off, the same to its end.
  var _liquid = false;
  VoidCallback? _stopWarm;
  var _gen = 0;

  @override
  void initState() {
    super.initState();
    ambienteWave.addListener(_onWave);
    WorldRehearsal.step.addListener(_rehearse);
    _open.addListener(_cut);
    _stopWarm = whenWarm(AmbientTide.warm);
  }

  /// In a rehearsal it goes where it's told, a frame at a time.
  void _rehearse() {
    final v = WorldRehearsal.step.value, wave = _wave;
    if (v == null || wave == null) return;
    v < 1 ? _open.value = v : _done(wave);
  }

  /// Tells the screen under it how much of it shows now.
  void _cut() {
    final wave = _wave;
    final size = context.size;
    SunnySky.raysOut = wave == null
        ? 1
        : ((_open.value - 0.7) / 0.3).clamp(0.0, 1.0);
    if (wave == null ||
        size == null ||
        _open.value <= wave.from ||
        _open.value >= 1) {
      _hole.value = null;
      waveFront.value = null;
      return;
    }
    final o = _originIn(size, wave.origin);
    final r = _reach(size, o) * _open.value;
    _hole.value = (
      origin: wave.origin,
      v: _open.value,
      // The picture's hole is a many-sided one, and the rim's light
      // lies on its edge: a little past it nothing is missed.
      past:
          3 +
          (_liquid
              ? LiquidWave.waver + LiquidWave.dropAt(r, after: wave.from).past
              : 0),
    );
    waveFront.value = (origin: o, radius: r);
  }

  /// Lets go of the shader that draws the old screen: it holds the whole
  /// picture too, and left to the garbage collector each change of world
  /// kept a screenful of the GPU's memory for who knows how long. Once
  /// nothing paints with it any more.
  void _drop(Paint? paint) {
    LiquidWave.letGo();
    final shader = paint?.shader;
    paint?.shader = null;
    shader?.dispose();
  }

  void _onWave() {
    final wave = ambienteWave.value;
    if (!mounted || wave == null || identical(wave.shot, _wave?.shot)) return;
    final gen = ++_gen;
    _drop(_paint);
    _liquid = LiquidWave.ready;
    final ratio = 1 / MediaQuery.devicePixelRatioOf(context);
    setState(() {
      _wave = wave;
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
    if (WorldRehearsal.on) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        if (!mounted || gen != _gen) return;
        final held = wave.from > 0;
        final time =
            (held
                ? const Duration(milliseconds: 650)
                : _liquid
                ? LiquidWave.duration
                : AmbientWave.duration) *
            (1 - wave.from);
        SkyParallax.busyFor(time);
        _open
            .animateTo(
              1,
              duration: time,
              curve: held
                  ? Curves.easeOutCubic
                  : _liquid
                  ? LiquidWave.curve
                  : AmbientWave.curve,
            )
            .whenCompleteOrCancel(() {
              if (mounted && gen == _gen) _done(wave);
            });
      });
    });
  }

  void _done(AmbienteWave wave) {
    _end(wave);
    _drop(_paint);
    setState(() {
      _wave = null;
      _paint = null;
    });
  }

  /// The wave over: what it held let go of.
  void _end(AmbienteWave wave) {
    ambienteOpening.value = false;
    SunnySky.raysOut = 1;
    _hole.value = null;
    waveFront.value = null;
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
    WorldRehearsal.step.removeListener(_rehearse);
    final wave = _wave;
    if (wave != null) _end(wave);
    _drop(_paint);
    _stopWarm?.call();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wave = _wave, paint = _paint;
    if (wave == null || paint == null) return const SizedBox.shrink();
    final to = AmbientScope.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ShotPainter(
            _open,
            wave.origin,
            paint,
            wave.from,
            liquid: _liquid ? (image: wave.shot, to: to) : null,
          ),
          child: CustomPaint(
            size: Size.infinite,
            painter: _RimPainter(
              _open,
              wave.origin,
              to,
              after: wave.from,
              liquid: _liquid,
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
  _ShotPainter(this.open, this.origin, this.shot, this.from, {this.liquid})
    : super(repaint: open);

  final Animation<double> open;
  final Offset? origin;
  final Paint shot;

  /// The picture itself and the world it opens to, to draw it as a liquid
  /// ([LiquidWave]); null for the mesh alone.
  final ({ui.Image image, Ambiente to})? liquid;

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
    if (liquid case final liquid?) {
      LiquidWave.paint(
        canvas,
        size,
        image: liquid.image,
        shot: shot,
        origin: o,
        reach: reach,
        v: v,
        after: from,
        to: liquid.to,
      );
      return;
    }
    final push = math.min(
      r * 0.4,
      _push * ((v - from) * 8).clamp(0.0, 1.0) * AmbientTide.held(v),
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
/// glow short ahead of it and long behind, over what its world brings with
/// it ([AmbientTide]: the day breaking, the night falling). Not an even hoop: the light gathers in crests here and
/// there along it, which slide round as it opens, as on a real wave.
class _RimPainter extends CustomPainter {
  _RimPainter(
    this.reveal,
    this.origin,
    this.to, {
    this.after = 0,
    this.liquid = false,
  }) : color = AmbientPalette.forAmbiente(to).accent,
       super(repaint: reveal);

  final Animation<double> reveal;
  final Offset? origin;
  final Ambiente to;
  final Color color;

  /// Nothing up to here: it's in the picture of the screen still ([_ShotPainter]).
  final double after;

  /// The edge is the liquid's own ([LiquidWave]): here only what the world
  /// brings with it, and the touch's spark.
  final bool liquid;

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

  @override
  void paint(Canvas canvas, Size size) {
    final v = reveal.value;
    if (v <= after || v >= 1) return;
    final o = _originIn(size, origin);
    final reach = _reach(size, o);
    final r = reach * v;
    if (r < 1) return;
    final drop = liquid ? LiquidWave.dropAt(r, after: after) : null;
    // What its world brings with it, under the line.
    AmbientTide.paint(
      canvas,
      size,
      to,
      origin: o,
      reach: reach,
      v: v,
      after: after,
      shaded: liquid,
      drop: drop,
    );
    _spark(canvas, o, drop?.ball ?? r, v);
    if (liquid) return;
    // Lit from the touch, and to the very edge of the screen: gone only as
    // it leaves it.
    final fade = math.min(1.0, v * 20) * AmbientTide.held(v);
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
    _edge(canvas, o, r, turned, fade);
  }

  static const _around = 160;
  static final _ways = Float32List.fromList([
    for (var i = 0; i < _around; i++) ...[
      math.cos(i * 2 * math.pi / _around),
      math.sin(i * 2 * math.pi / _around),
    ],
  ]);

  /// The light along the line at each of [_ways], from its crests.
  static final _lit = Float32List.fromList([
    for (var i = 0, k = 0; i < _around; i++)
      () {
        final at = i / _around;
        while (_along[k + 1] < at) {
          k++;
        }
        final part = (at - _along[k]) / (_along[k + 1] - _along[k]);
        return _light[k] + (_light[k + 1] - _light[k]) * part;
      }(),
  ]);

  /// The edge across, by world: how far from the line, then the light there
  /// as red, green and blue, first what's the same all along it (its glow),
  /// then what gathers in the crests (the line, and its light parted as
  /// thick glass parts it: one color just past it, another just within).
  static final _across = [
    for (final to in Ambiente.values)
      () {
        final own = AmbientPalette.forAmbiente(to).accent;
        final bright = Color.lerp(own, Colors.white, 0.55)!;
        final (past, within) = switch (to) {
          Ambiente.tsuki => (const Color(0xFF8A5CFF), const Color(0xFF4CF0FF)),
          Ambiente.sunny => (const Color(0xFFFF4F5E), const Color(0xFFFFE27A)),
        };
        // The day's own light already lies there, and covers the glow.
        final glow = to == Ambiente.tsuki ? 1.0 : 0.0;
        return [
          for (final (off, even, tint, crest) in [
            (_ahead, 0.0, own, 0.0),
            (_ahead * 0.4, 0.07, own, 0.0),
            (3.6, 0.18, past, 0.0),
            (2.6, 0.2, past, 0.62),
            (1.0, 0.24, past, 0.66),
            (0.45, 0.26, bright, 1.0),
            (-0.45, 0.26, bright, 1.0),
            (-1.0, 0.25, within, 0.6),
            (-2.8, 0.23, within, 0.55),
            (-4.0, 0.21, within, 0.0),
            (-_behind * 0.4, 0.05, own, 0.0),
            (-_behind, 0.0, own, 0.0),
          ])
            [
              off,
              own.r * even * glow,
              own.g * even * glow,
              own.b * even * glow,
              tint.r * crest,
              tint.g * crest,
              tint.b * crest,
            ],
        ];
      }(),
  ];
  static final _rings = _across.first.length;
  static final _at = Float32List(_rings * _around * 2);
  static final _tint = Int32List(_rings * _around);
  static final _order = () {
    final order = Uint16List((_rings - 1) * _around * 6);
    var k = 0;
    for (var ring = 0; ring < _rings - 1; ring++) {
      for (var i = 0; i < _around; i++) {
        final a = ring * _around + i, b = ring * _around + (i + 1) % _around;
        for (final p in [a, b, a + _around, b, b + _around, a + _around]) {
          order[k++] = p;
        }
      }
    }
    return order;
  }();
  static final _add = Paint()..blendMode = BlendMode.plus;

  /// The whole edge in one draw, a mesh from buffers made once: no gradient
  /// and no stroke worked out again on each frame.
  void _edge(Canvas canvas, Offset o, double r, double turned, double fade) {
    // The crests slide round: read from further along.
    final slid = turned / (2 * math.pi) * _around;
    final step = slid.floor(), part = slid - step;
    var k = 0, c = 0;
    for (final ring in _across[to.index]) {
      final out = math.max(0.0, r + ring[0]);
      final er = ring[1] * fade, eg = ring[2] * fade, eb = ring[3] * fade;
      final cr = ring[4] * fade, cg = ring[5] * fade, cb = ring[6] * fade;
      for (var i = 0; i < _around; i++) {
        _at[k++] = o.dx + _ways[i * 2] * out;
        _at[k++] = o.dy + _ways[i * 2 + 1] * out;
        final l =
            _lit[(i - step) % _around] * (1 - part) +
            _lit[(i - step - 1) % _around] * part;
        final red = er + cr * l, green = eg + cg * l, blue = eb + cb * l;
        final most = math.max(red, math.max(green, blue));
        if (most < 0.002) {
          _tint[c++] = 0;
          continue;
        }
        final whole = 255 / most;
        _tint[c++] =
            ((math.min(1.0, most) * 255).round() << 24) |
            ((red * whole).round() << 16) |
            ((green * whole).round() << 8) |
            (blue * whole).round();
      }
    }
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      colors: _tint,
      indices: _order,
    );
    canvas.drawVertices(mesh, BlendMode.dst, _add);
    mesh.dispose();
  }

  static final _born = GlowBatch(2);

  /// The touch strikes a light, and the circle grows out of it: without it
  /// the first frames were a flat coin of the other sky.
  void _spark(Canvas canvas, Offset o, double r, double v) {
    if (after > 0 || v >= 0.2) return;
    final left = 1 - v / 0.2;
    final lit = left * left;
    _born
      ..set(0, o.dx, o.dy, 46 + r * 1.5, rgbOf(color), 0.95 * lit)
      ..set(1, o.dx, o.dy, 16 + r * 0.95, 0xFFFFFF, 0.9 * lit)
      ..draw(canvas);
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.reveal != reveal ||
      old.origin != origin ||
      old.to != to ||
      old.after != after;
}
