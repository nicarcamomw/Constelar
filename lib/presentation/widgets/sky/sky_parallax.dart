import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How far Inicio has scrolled over the shell's sky: its layers follow at
/// their own depth, the far ones slower, so the sky has room in it.
abstract final class SkyParallax {
  static final scroll = ValueNotifier<double>(0);

  static final _time = Stopwatch()..start();
  static var _until = -1, _scrollUntil = -1;

  static void _busy(int ms) =>
      _until = math.max(_until, _time.elapsedMilliseconds + ms);

  /// A list moved on this frame (under the finger, or carried by a fling).
  static void moved() {
    _busy(120);
    _scrollUntil = _time.elapsedMilliseconds + 120;
  }

  /// Something will move over the whole screen for [length] (Tsuki and
  /// Sunny trading places).
  static void busyFor(Duration length) => _busy(length.inMilliseconds + 60);

  /// Whether the screen is moving now: drawn on every one of its frames
  /// (90, 120 a second), not only on the sky's 30.
  static bool get moving => _time.elapsedMilliseconds < _until;

  /// Whether what moves is a list (not the worlds trading places, where the
  /// body coming in is what's looked at).
  static bool get scrolling => _time.elapsedMilliseconds < _scrollUntil;
}

/// How far the sky's layers reach past the bottom with parallax: their
/// pictures are that much taller than the screen, and are painted ahead of
/// time at that size.
const skyStillReach = 28.0;
const skyLivingReach = 60.0;

/// A layer of the sky that slides up by [depth] of the scroll (at most
/// [reach] pixels), easing after it. It only moves (a layer already painted
/// is shifted, nothing is built nor painted again), and it reaches [reach]
/// past the bottom so no gap opens as it rises. A child of the sky's Stack.
class ParallaxLayer extends StatelessWidget {
  const ParallaxLayer({
    super.key,
    required this.depth,
    required this.reach,
    required this.child,
  });

  final double depth;
  final double reach;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    top: 0,
    right: 0,
    bottom: -reach,
    child: _Drift(depth: depth, reach: reach, child: child),
  );
}

class _Drift extends StatefulWidget {
  const _Drift({required this.depth, required this.reach, required this.child});
  final double depth, reach;
  final Widget child;

  @override
  State<_Drift> createState() => _DriftState();
}

class _DriftState extends State<_Drift> with SingleTickerProviderStateMixin {
  late final _way = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );
  late double _from = _goal, _to = _goal;

  double get _goal =>
      -(SkyParallax.scroll.value * widget.depth).clamp(0.0, widget.reach);

  /// Where it is now, on its way after the scroll.
  double get _dy =>
      _from + (_to - _from) * Curves.easeOut.transform(_way.value);

  @override
  void initState() {
    super.initState();
    // Now, not when first asked for: that can be as all of this goes.
    _way;
    SkyParallax.scroll.addListener(_follow);
  }

  void _follow() {
    final goal = _goal;
    // Risen all it can: the rest of the scroll is nothing to it.
    if (goal == _to) return;
    _from = _dy;
    _to = goal;
    _way.forward(from: 0);
  }

  @override
  void dispose() {
    SkyParallax.scroll.removeListener(_follow);
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Flow(
    delegate: _DriftDelegate(this),
    clipBehavior: Clip.none,
    children: [widget.child],
  );
}

class _DriftDelegate extends FlowDelegate {
  _DriftDelegate(this.layer) : super(repaint: layer._way);
  final _DriftState layer;

  // As big as the layer, as if it weren't there.
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      constraints;

  @override
  void paintChildren(FlowPaintingContext context) => context.paintChild(
    0,
    transform: Matrix4.translationValues(0, layer._dy, 0),
  );

  @override
  bool shouldRepaint(_DriftDelegate old) => old.layer != layer;
}
