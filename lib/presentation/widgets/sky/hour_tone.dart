import 'package:flutter/widgets.dart';

import '../../../domain/logic/body_tone.dart';

/// Builds a body in the [tone] of the hour, easing into a new one over a
/// couple of seconds when the hour turns (at once with reduced motion).
class HourTone extends StatelessWidget {
  const HourTone({super.key, required this.tone, required this.builder});

  final BodyTone tone;
  final Widget Function(BuildContext context, BodyTone tone) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<BodyTone>(
    tween: _ToneTween(end: tone),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(seconds: 2),
    curve: Curves.easeInOut,
    builder: (context, t, _) => builder(context, t),
  );
}

class _ToneTween extends Tween<BodyTone> {
  _ToneTween({super.end});

  @override
  BodyTone lerp(double t) => BodyTone.lerp(begin ?? end!, end!, t);
}
