import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';
import 'sky/sky_clock.dart';

/// Moves a gradient sideways by [widths] of what it paints.
class _Slide extends GradientTransform {
  const _Slide(this.widths);
  final double widths;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * widths, 0, 0);
}

/// Every so often a band of light, gold to blue, passes over white words.
/// On the sky's [clock]: no frames of its own.
class Sheen extends StatelessWidget {
  const Sheen({super.key, required this.clock, required this.child});

  final SkyClock clock;
  final Widget child;

  /// Seconds from one pass to the next, when in them it starts, and how
  /// long it takes.
  static const _every = 10.0, _from = 2.4, _pass = 4.0;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ListenableBuilder(
      listenable: clock,
      builder: (_, child) {
        final k = (clock.t % _every - _from) / _pass;
        // Between passes the words are just words: no mask to pay for.
        if (k <= 0 || k >= 1) return child!;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (box) => LinearGradient(
            colors: const [
              AppColors.luna,
              SunnyColors.sol,
              SunnyColors.corazon,
              AppColors.seron,
              AppColors.luna,
            ],
            stops: const [0.3, 0.42, 0.5, 0.58, 0.7],
            transform: _Slide(Curves.easeInOutSine.transform(k) * 1.5 - 0.75),
          ).createShader(box),
          child: child,
        );
      },
      child: child,
    ),
  );
}
