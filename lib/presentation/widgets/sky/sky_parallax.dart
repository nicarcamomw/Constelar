import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How far the page has scrolled over the shell's sky: its layers go with it
/// at their own depth, the far ones less, so the sky has room in it.
abstract final class SkyParallax {
  static final scroll = ValueNotifier<double>(0);

  /// Another page, scrolled to [pixels], took the place of the last: the
  /// layers ease to where that leaves them. A finger's scroll sets [scroll]
  /// itself, and they go with it: easing after it too, the sky went on
  /// moving by itself once the page had stopped.
  static void goTo(double pixels) {
    if (scroll.value == pixels) return;
    _easing = true;
    scroll.value = pixels;
    _easing = false;
  }

  static var _easing = false;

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
/// time at that size. Few: the sky is felt to be far, not seen to move.
const skyStillReach = 5.0;
const skyLivingReach = 10.0;

/// A layer of the sky that slides up with the scroll, in the same frame: by
/// [depth] of it at first and less and less, never past [reach] pixels nor
/// stopping short there. It only moves (a layer already painted is shifted,
/// nothing is built nor painted again), and it reaches [reach] past the
/// bottom so no gap opens as it rises. A child of the sky's Stack.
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

  /// Where the scroll puts it.
  late final _goal = ValueNotifier(_goalNow);

  /// What's left of the way from another page's, as [_way] starts.
  var _left = 0.0;

  double get _goalNow =>
      -widget.reach *
      (1 -
          math.exp(
            -math.max(0.0, SkyParallax.scroll.value) *
                widget.depth /
                widget.reach,
          ));

  double get _dy =>
      _goal.value + _left * (1 - Curves.easeOut.transform(_way.value));

  @override
  void initState() {
    super.initState();
    // Now, not when first asked for: that can be as all of this goes.
    _way;
    _goal;
    SkyParallax.scroll.addListener(_follow);
  }

  void _follow() {
    if (SkyParallax._easing) {
      final from = _dy;
      _goal.value = _goalNow;
      _left = from - _goal.value;
      _way.forward(from: 0);
    } else {
      _goal.value = _goalNow;
    }
  }

  @override
  void dispose() {
    SkyParallax.scroll.removeListener(_follow);
    _way.dispose();
    _goal.dispose();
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
  _DriftDelegate(this.layer)
    : super(repaint: Listenable.merge([layer._goal, layer._way]));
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
