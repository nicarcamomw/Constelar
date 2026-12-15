import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';

/// Lets a piece of the page pass from one ambiente's colors to the other's
/// gently, instead of in one frame: as Tsuki and Sunny trade places, the
/// piece as it looked in the old ambiente fades out over itself as it looks
/// in the new one.
///
/// Each side is pinned to its own ambiente, so the one going out keeps its
/// old colors to the end. Only the one coming in answers touches. Meant for
/// small pieces (the header, the bar's items): both are built while it
/// fades, and nothing at all once it's done.
///
/// The side going out is the same element it was (nothing in it is built
/// again on the change's heavy frame), and its own motion rests while it
/// fades: a flame or a ring still turning there would only be drawn to be
/// faded.
class AmbientCrossfade extends StatelessWidget {
  const AmbientCrossfade({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 520),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final Ambiente ambiente = AmbientScope.of(context);
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.center,
        children: [
          for (final p in previous) _side(p, leaving: true),
          if (current != null) _side(current, leaving: false),
        ],
      ),
      child: AmbientScope(
        key: ValueKey(ambiente),
        ambiente: ambiente,
        child: child,
      ),
    );
  }

  /// Either side in the same wrapping, keyed as the switcher keys it: the
  /// one that starts going out keeps its element.
  static Widget _side(Widget w, {required bool leaving}) => IgnorePointer(
    key: w.key,
    ignoring: leaving,
    child: TickerMode(enabled: !leaving, child: w),
  );
}
