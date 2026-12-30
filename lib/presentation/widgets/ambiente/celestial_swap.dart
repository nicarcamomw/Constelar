import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../navigation/launch_cover.dart';
import '../../navigation/steady_controller.dart';
import '../sky/body_fade.dart';
import '../sky/glow_batch.dart';
import '../sky/home_body.dart';
import '../sky/sky_parallax.dart';
import 'ambient_backdrop.dart';
import 'ambiente_warmup.dart';
import 'world_rehearsal.dart';
import '../settled_fade.dart';

/// The moon and the sun on one wheel, turning about a point far below
/// them: as the ambiente changes it turns, the one there goes down and out
/// to its side and the other rises in from the opposite one. To Sunny the
/// moon leaves by the left and the sun comes from the right (where each
/// half of the switch is); back to Tsuki, the other way. A faint arc of
/// light, the wheel's rim, shows its path while it turns.
///
/// Only at a change, only where it's seen (not in a tab out of sight), and
/// never with reduced motion: then the body is simply the other one. The
/// body leaving keeps its state, so nothing it holds starts over.
class CelestialSwap extends StatefulWidget {
  const CelestialSwap({
    super.key,
    required this.ambiente,
    required this.tsuki,
    required this.sunny,
  });

  final Ambiente ambiente;
  final Widget tsuki;
  final Widget sunny;

  /// How long the wheel takes to turn: about as long as the new sky takes
  /// to open behind it.
  static const duration = Duration(milliseconds: 1050);

  @override
  State<CelestialSwap> createState() => _CelestialSwapState();
}

class _CelestialSwapState extends State<CelestialSwap>
    with SingleTickerProviderStateMixin {
  late final _turn = SteadyController.long(
    vsync: this,
    duration: CelestialSwap.duration,
    value: 1,
  );

  /// The body going out while the wheel turns; null at rest.
  Ambiente? _leaving;

  /// One per body: the one going out is drawn from a picture of itself,
  /// taken once as the turn starts, so its own GPU work isn't done again on
  /// every frame of its way out.
  final _snaps = {for (final a in Ambiente.values) a: SnapshotController()};

  /// How much of each is seen, for the one coming in to draw itself so.
  final _fades = {for (final a in Ambiente.values) a: BodyFade()};

  /// How far apart the two sit on the wheel, in radians.
  static const _apart = 0.8;

  /// The wheel's radius, from its hub far below to a body's center.
  static const _reach = HomeBody.size * 2.3;

  /// Room around a body for its light, in its picture.
  static const _room = 64.0;

  /// A heavy dial turning: slow off the mark, quick through the middle, and
  /// a long, soft stop right in its place. Never past it: a body that went
  /// over, stood still and slid back a few pixels looked stuck.
  static const _curve = Cubic(0.45, 0, 0.1, 1);

  var _generation = 0;

  /// The bodies built. The other one is built soon after the app opens and
  /// then waits out of sight, still: a turn only brings it in, it never
  /// makes a body (its GPU program, its pictures) on the switch's frame.
  late final _built = {widget.ambiente};
  VoidCallback? _stopWaiting;

  @override
  void initState() {
    super.initState();
    WorldRehearsal.step.addListener(_rehearse);
    _stopWaiting = whenWarm(() {
      _stopWaiting = null;
      if (mounted) setState(() => _built.addAll(Ambiente.values));
    }, delay: const Duration(milliseconds: 600));
  }

  @override
  void didUpdateWidget(CelestialSwap old) {
    super.didUpdateWidget(old);
    if (old.ambiente == widget.ambiente) return;
    final gen = ++_generation;
    // Coming back mid-turn: drawn live again at once.
    _snaps[widget.ambiente]!.allowSnapshotting = false;
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _turn.value = 1;
      _rest();
      return;
    }
    _leaving = old.ambiente;
    _turn.value = 0;
    if (WorldRehearsal.on) return;
    // The frame the ambiente changes is the heavy one: the wheel waits it
    // out and starts on the next, smooth from its first step (as the sky).
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        if (!mounted || gen != _generation) return;
        final leaving = _leaving;
        if (leaving != null) _snaps[leaving]!.allowSnapshotting = true;
        SkyParallax.busyFor(CelestialSwap.duration);
        _turn.forward(from: 0).whenCompleteOrCancel(() {
          if (mounted && gen == _generation) setState(_rest);
        });
      });
    });
  }

  /// In a rehearsal the wheel goes where it's told, a frame at a time.
  void _rehearse() {
    final v = WorldRehearsal.step.value, leaving = _leaving;
    if (v == null || v == 0 || leaving == null) return;
    _generation++;
    if (v < 1) {
      _snaps[leaving]!.allowSnapshotting = true;
      _turn.value = v;
    } else {
      _turn.value = 1;
      setState(_rest);
    }
  }

  /// At rest: one body, drawn live.
  void _rest() {
    _leaving = null;
    for (final c in _snaps.values) {
      c.allowSnapshotting = false;
    }
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    WorldRehearsal.step.removeListener(_rehearse);
    _turn.dispose();
    for (final c in _snaps.values) {
      c.dispose();
    }
    for (final f in _fades.values) {
      f.dispose();
    }
    super.dispose();
  }

  Widget _body(Ambiente a) => a == Ambiente.sunny ? widget.sunny : widget.tsuki;

  @override
  Widget build(BuildContext context) {
    final leaving = _leaving, turning = leaving != null;
    final current = widget.ambiente;
    // To Sunny the wheel turns left (counterclockwise); to Tsuki, right.
    final sign = current == Ambiente.sunny ? 1.0 : -1.0;

    // Keyed by body, the same shape coming or going: the one leaving is the
    // same element it was, nothing in it starts over. A frame of the turn
    // only moves and fades layers: nothing is built or laid out again.
    Widget onWheel(Ambiente a, {required bool arriving, bool waiting = false}) {
      final place = _Place(
        sign: arriving ? sign : -sign,
        // Waiting, it's where the next turn ends: whole and in its place,
        // for the one time it's drawn under the launch screen.
        arriving: arriving || waiting,
        apart: _apart,
        curve: _curve,
      );
      // The one going out is one picture, which fades with no layer; the
      // one coming in, live, draws itself fainter (see [BodyFade]).
      final fade = _fades[a]!, seen = _turn.drive(_Fade(place));
      final itself = arriving && turning && fade.alone;
      fade.opacity = itself ? seen : kAlwaysCompleteAnimation;
      return KeyedSubtree(
        key: ValueKey(a),
        // Going out it takes no touches, and its own motion rests: the
        // picture of it is what turns.
        child: IgnorePointer(
          ignoring: !arriving,
          child: TickerMode(
            enabled: arriving,
            child: _Waiting(
              waiting: waiting,
              child: SettledFade(
                opacity: itself ? kAlwaysCompleteAnimation : seen,
                child: MatrixTransition(
                  animation: _turn,
                  onTransform: (v) => place.matrix(v, _reach),
                  child: SizedBox(
                    height: HomeBody.height,
                    // Room around it on every side, for its glow. Not a
                    // LayoutBuilder: the body's own motion (its sparks, on
                    // every beat of the sky) would lay one out again, and
                    // draw the whole screen over, each frame.
                    child: CustomSingleChildLayout(
                      delegate: const _Roomy(_room),
                      child: SnapshotWidget(
                        controller: _snaps[a]!,
                        child: Padding(
                          padding: const EdgeInsets.all(_room),
                          child: RepaintBoundary(
                            child: BodyFadeScope(fade: fade, child: _body(a)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    _built.add(current);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Waiting out of sight, first: under all the others.
        for (final a in Ambiente.values)
          if (a != current && a != leaving && _built.contains(a))
            onWheel(a, arriving: false, waiting: true),
        if (turning)
          Positioned.fill(
            child: IgnorePointer(
              // Its own layer: the rim repainting touches nothing else.
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _Rim(
                    _turn,
                    from: leaving == Ambiente.sunny
                        ? SunnyColors.sol
                        : AppColors.seron,
                    to: current == Ambiente.sunny
                        ? SunnyColors.sol
                        : AppColors.seron,
                    sign: sign,
                    reach: _reach,
                    apart: _apart,
                  ),
                ),
              ),
            ),
          ),
        // Going out, under the one arriving.
        if (leaving != null) onWheel(leaving, arriving: false),
        // The wave's light over it as it goes by.
        if (turning)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _Lit(
                    _turn,
                    place: _Place(
                      sign: -sign,
                      arriving: false,
                      apart: _apart,
                      curve: _curve,
                    ),
                    light: current == Ambiente.sunny
                        ? const Color(0xFFFFC25C)
                        : const Color(0xFF8FE0FF),
                    reach: _reach,
                    here: () => context.findRenderObject() as RenderBox?,
                  ),
                ),
              ),
            ),
          ),
        onWheel(current, arriving: true),
      ],
    );
  }
}

/// Its child out of sight while it's [waiting], but for once as the app
/// opens, under the launch screen ([LaunchCover.rehearsing]): its face, its
/// light and its ground are drawn then, not on the first change to it.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.waiting, required this.child});

  final bool waiting;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: LaunchCover.rehearsing,
    builder: (context, rehearsing, child) =>
        Offstage(offstage: waiting && !rehearsing, child: child),
    child: child,
  );
}

/// Its child [room] larger on every side, centered over it.
class _Roomy extends SingleChildLayoutDelegate {
  const _Roomy(this.room);

  final double room;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tight(
        Size(constraints.maxWidth + 2 * room, constraints.maxHeight + 2 * room),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (size.width - childSize.width) / 2,
    (size.height - childSize.height) / 2,
  );

  @override
  bool shouldRelayout(_Roomy old) => old.room != room;
}

/// Where a body is on the wheel at a point of the turn: 0 at the top,
/// ±apart out of sight below its side.
class _Place {
  const _Place({
    required this.sign,
    required this.arriving,
    required this.apart,
    required this.curve,
  });

  /// The side it goes to (leaving) or comes from (arriving).
  final double sign;
  final bool arriving;
  final double apart;
  final Curve curve;

  double angle(double v) {
    final t = curve.transform(v);
    return arriving ? sign * apart * (1 - t) : sign * apart * t.clamp(0.0, 1.0);
  }

  /// 0 at the top, 1 out of sight.
  double off(double v) => (angle(v).abs() / apart).clamp(0.0, 1.0);

  /// Turned about the hub [reach] below its center, and a little smaller
  /// down the wheel: it goes behind.
  Matrix4 matrix(double v, double reach) {
    final a = angle(v);
    if (a == 0) return Matrix4.identity();
    final s = 1 - 0.22 * off(v);
    return Matrix4.translationValues(0, reach, 0)
      ..multiply(Matrix4.rotationZ(a))
      ..multiply(Matrix4.translationValues(0, -reach, 0))
      ..multiply(Matrix4.diagonal3Values(s, s, 1));
  }
}

/// Dimmer down the wheel, gone out of sight.
class _Fade extends Animatable<double> {
  const _Fade(this.place);
  final _Place place;

  @override
  double transform(double t) =>
      (1 - math.pow(place.off(t), 2.2)).clamp(0.0, 1.0).toDouble();
}

/// The body going out, lit by the wave as it goes by: the light runs down
/// both its sides with the edge of the wave, and is left behind on it for a
/// moment. One small mesh, and nothing once it's past.
class _Lit extends CustomPainter {
  _Lit(
    this.turn, {
    required this.place,
    required this.light,
    required this.reach,
    required this.here,
  }) : super(repaint: waveFront);

  final Animation<double> turn;
  final _Place place;
  final Color light;
  final double reach;
  final RenderBox? Function() here;

  static const _around = 96;

  /// Across its edge, from within to without: how far (in radii), how lit.
  static const _across = [
    (0.55, 0.0),
    (0.8, 0.14),
    (0.94, 0.5),
    (0.99, 1.0),
    (1.015, 0.7),
    (1.07, 0.22),
    (1.2, 0.0),
  ];

  /// How long the light stays behind the wave's edge, in logical pixels.
  static const _stays = 105.0;

  static final _at = Float32List(_across.length * _around * 2);
  static final _tint = Int32List(_across.length * _around);
  static final _order = () {
    final order = Uint16List((_across.length - 1) * _around * 6);
    var k = 0;
    for (var ring = 0; ring < _across.length - 1; ring++) {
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

  @override
  void paint(Canvas canvas, Size size) {
    final front = waveFront.value, box = here();
    if (front == null || box == null || !box.hasSize) return;
    final o = box.globalToLocal(front.origin);
    final matrix = place.matrix(turn.value, reach);
    final mid = size.center(Offset.zero);
    final c = mid + MatrixUtils.transformPoint(matrix, Offset.zero);
    final body = HomeBody.size / 2 * (1 - 0.22 * place.off(turn.value));
    final far = (c - o).distance;
    if (front.radius < far - body * 1.3 ||
        front.radius > far + body + _stays * 2.4) {
      return;
    }
    final rgb = rgbOf(light);
    var any = false;
    for (var i = 0; i < _around; i++) {
      final a = i * 2 * math.pi / _around;
      final way = Offset(math.cos(a), math.sin(a));
      final behind = (front.radius - (c + way * body - o).distance) / _stays;
      final lit = math.exp(-behind * behind * (behind < 0 ? 6 : 1.1));
      for (final (ring, (out, strong)) in _across.indexed) {
        final k = ring * _around + i;
        _at[k * 2] = c.dx + way.dx * body * out;
        _at[k * 2 + 1] = c.dy + way.dy * body * out;
        final alpha = (strong * lit * 0.95 * 255).round();
        if (alpha > 1) any = true;
        _tint[k] = (alpha << 24) | rgb;
      }
    }
    if (!any) return;
    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      _at,
      colors: _tint,
      indices: _order,
    );
    canvas.drawVertices(mesh, BlendMode.dst, _add);
    mesh.dispose();
  }

  @override
  bool shouldRepaint(_Lit old) => true;
}

/// The wheel's rim while it turns: a thin arc through both bodies' path,
/// from the light leaving to the light arriving, there only mid-turn.
class _Rim extends CustomPainter {
  _Rim(
    this.t, {
    required this.from,
    required this.to,
    required this.sign,
    required this.reach,
    required this.apart,
  }) : super(repaint: t);

  final Animation<double> t;
  final Color from, to;
  final double sign, reach, apart;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v <= 0 || v >= 1) return;
    final shown = math.pow(math.sin(v * math.pi), 1.5).toDouble();
    final hub = size.center(Offset.zero) + Offset(0, reach);
    final rect = Rect.fromCircle(center: hub, radius: reach);
    // Straight up from the hub, swept both ways as far as the bodies go.
    const up = -math.pi / 2;
    final start = up - apart * 1.15;
    final sweep = apart * 2.3;
    // The leaving light on the side it goes to, the arriving one where it
    // comes from.
    final a = sign > 0 ? from : to, b = sign > 0 ? to : from;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.sweep(
        hub,
        [
          a.withValues(alpha: 0),
          a.withValues(alpha: 0.4 * shown),
          Color.lerp(a, b, 0.5)!.withValues(alpha: 0.3 * shown),
          b.withValues(alpha: 0.4 * shown),
          b.withValues(alpha: 0),
        ],
        const [0, 0.2, 0.5, 0.8, 1],
        TileMode.clamp,
        start,
        start + sweep,
      );
    // A soft band and a fine line on it: no blur, cheap on every frame.
    canvas.drawArc(rect, start, sweep, false, paint..strokeWidth = 7);
    canvas.drawArc(rect, start, sweep, false, paint..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_Rim old) =>
      old.t != t ||
      old.from != from ||
      old.to != to ||
      old.sign != sign ||
      old.reach != reach;
}
