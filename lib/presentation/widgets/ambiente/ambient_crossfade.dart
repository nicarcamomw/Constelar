import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../state/ambiente_providers.dart' show ambienteWave;
import 'ambiente_warmup.dart';
import 'held_look.dart';
import '../settled_fade.dart';

/// Lets a piece of the page pass from one ambiente's colors to the other's
/// gently, instead of in one frame: as Tsuki and Sunny trade places, the
/// piece as it looked in the old ambiente fades out over itself as it looks
/// in the new one.
///
/// Each side is pinned to its own ambiente, so the one going out keeps its
/// old colors to the end. Only the one coming in answers touches. Meant for
/// small pieces (the header, the nav bar).
///
/// Soon after the app opens (see [AmbienteWarmup]) the other world's side is
/// built too, and waits out of sight (not drawn, its motion at rest): the change then
/// builds nothing new on its heavy frame, it only shows that side. The side
/// going out is the same element it was, and its own motion rests while it
/// fades: a flame or a ring still turning there would only be drawn to be
/// faded.
///
/// Its [child] reads the ambiente from where it's put (each side in its own
/// world), never from around the crossfade.
class AmbientCrossfade extends StatefulWidget {
  const AmbientCrossfade({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 520),
  });

  final Widget child;
  final Duration duration;

  @override
  State<AmbientCrossfade> createState() => _AmbientCrossfadeState();
}

class _AmbientCrossfadeState extends State<AmbientCrossfade>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );
  late final _in = CurvedAnimation(parent: _fade, curve: Curves.easeOutCubic);

  /// Going out, the mirror of coming in: quick at first.
  late final _out = ReverseAnimation(_in);

  Ambiente? _shown;
  Ambiente? _leaving;

  /// The sides built, and what each was last given: the one out of sight
  /// keeps its last [AmbientCrossfade.child] (nothing there is built again
  /// while it waits), and takes the newest only as it comes in.
  final _sides = <Ambiente, Widget>{};
  VoidCallback? _stopWaiting;
  var _generation = 0;

  @override
  void initState() {
    super.initState();
    // A frame after Inicio's own world, not on the same one.
    _stopWaiting = whenWarm(
      _warmOther,
      delay: const Duration(milliseconds: 200),
    );
  }

  void _warmOther() {
    _stopWaiting = null;
    if (!mounted) return;
    setState(() {
      for (final a in Ambiente.values) {
        _sides.putIfAbsent(a, () => widget.child);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = AmbientScope.of(context);
    final was = _shown;
    _shown = a;
    if (was == null || was == a) return;
    final gen = ++_generation;
    // Under the wave ([AmbientWave]) the new look is simply there inside
    // its circle: fading too would show both at once in it.
    if (MediaQuery.disableAnimationsOf(context) ||
        ambienteWave.value != null ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _leaving = null;
      _fade.value = 1;
      return;
    }
    _leaving = was;
    _fade.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted && gen == _generation) setState(() => _leaving = null);
    });
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    _in.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown!;
    _sides[shown] = widget.child;
    final leaving = _leaving;
    if (leaving != null) _sides[leaving] = widget.child;
    return Stack(
      alignment: Alignment.center,
      children: [
        // Keyed and always in the same order: a side keeps its element,
        // shown, going or waiting.
        for (final a in Ambiente.values)
          if (_sides[a] case final child?)
            KeyedSubtree(
              key: ValueKey(a),
              child: Offstage(
                offstage: a != shown && a != leaving,
                // Only the side coming in answers touches; the one going
                // out keeps its colors to the end, its motion at rest.
                child: IgnorePointer(
                  ignoring: a != shown,
                  child: TickerMode(
                    enabled: a == shown,
                    child: SettledFade(
                      opacity: a == shown
                          ? _in
                          : a == leaving
                          ? _out
                          : kAlwaysDismissedAnimation,
                      child: FixedLook(ambiente: a, child: child),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
