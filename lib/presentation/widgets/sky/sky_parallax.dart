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
/// is shifted, nothing is painted again), and it reaches [reach] past the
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
    child: ValueListenableBuilder<double>(
      valueListenable: SkyParallax.scroll,
      child: child,
      builder: (context, scroll, child) => TweenAnimationBuilder<double>(
        tween: Tween(end: -(scroll * depth).clamp(0.0, reach)),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: child,
        builder: (context, dy, child) =>
            Transform.translate(offset: Offset(0, dy), child: child),
      ),
    ),
  );
}
