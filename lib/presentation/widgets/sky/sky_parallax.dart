import 'package:flutter/widgets.dart';

/// How far Inicio has scrolled over the shell's sky: its layers follow at
/// their own depth, the far ones slower, so the sky has room in it.
abstract final class SkyParallax {
  static final scroll = ValueNotifier<double>(0);
}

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
