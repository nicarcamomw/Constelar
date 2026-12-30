import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../navigation/hands_off.dart';
import '../../navigation/launch_cover.dart';
import '../../navigation/tab_carousel.dart';
import '../../state/ambiente_providers.dart' show ambienteWave;
import '../settled_fade.dart';
import 'held_look.dart';

/// One screen per ambiente in the same place (a tab of the nav bar): Tsuki's
/// or Sunny's. Both are kept, each in its own world's colors; the one not
/// shown waits built, still and out of sight, so a change of world only
/// trades which is seen, here and in every tab behind.
///
/// Made again at each change, the tabs behind were three frames of several
/// times a frame's time, one after another, right after the sky had opened:
/// the sun and the moon stumbled at each.
///
/// The other world's is built while the app opens, after the tabs (see
/// [LaunchCover]), or on a quiet moment later, [order] apart; or as it's
/// needed, if the world changes with the tab in sight before that.
class PorAmbiente extends StatefulWidget {
  const PorAmbiente({
    super.key,
    required this.tsuki,
    required this.sunny,
    this.order = 0,
  });

  final Widget tsuki;
  final Widget sunny;

  /// Its place in line among the tabs.
  final int order;

  /// How long after its tab the other world's is built, and the gap between
  /// tabs.
  static const after = Duration(milliseconds: 3000);
  static const gap = Duration(milliseconds: 900);

  @override
  State<PorAmbiente> createState() => _PorAmbienteState();
}

class _PorAmbienteState extends State<PorAmbiente>
    with SingleTickerProviderStateMixin {
  final _built = <Ambiente>{};
  Ambiente? _shown;
  QuietJob? _ahead;

  /// The world shown, coming in with no wave over the screen to bring it.
  late final _fade = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
    value: 1,
  );
  late final _in = CurvedAnimation(parent: _fade, curve: AppMotion.enter);

  /// Whether it's in sight, heard without depending on it: coming in or
  /// out of sight rebuilds nothing.
  ValueListenable<TickerModeData>? _sight;

  bool get _seen => _sight?.value.enabled ?? true;

  @override
  void initState() {
    super.initState();
    if (LaunchCover.up) {
      LaunchCover.during(30 + widget.order, _both, otherwise: Duration.zero);
    } else {
      _later();
    }
  }

  void _later() => _ahead = QuietJob(
    PorAmbiente.after + PorAmbiente.gap * widget.order,
    _both,
  );

  void _both() {
    if (!mounted || _built.length == Ambiente.values.length) return;
    setState(() => _built.addAll(Ambiente.values));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sight = TickerMode.getValuesNotifier(context);
    if (!identical(sight, _sight)) {
      _sight?.removeListener(_heard);
      _sight = sight..addListener(_heard);
    }
    final a = AmbientScope.of(context);
    if (_shown == a) return;
    final first = _shown == null;
    _shown = a;
    if (first || _seen) _built.add(a);
    if (first) return;
    if (_seen &&
        ambienteWave.value == null &&
        !MediaQuery.disableAnimationsOf(context)) {
      _fade.forward(from: 0);
    } else {
      _fade.value = 1;
    }
    // Behind, the new one is drawn once out of sight, when all is still.
    if (!_seen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) TabCarousel.drawAhead(context);
      });
    }
  }

  /// Come into sight in a world not built yet: now.
  void _heard() {
    if (!_seen || _built.contains(_shown)) return;
    _built.add(_shown!);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sight?.removeListener(_heard);
    _ahead?.cancel();
    _in.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (final a in Ambiente.values)
        if (_built.contains(a))
          WorldSide(
            key: ValueKey(a),
            shown: a == _shown,
            child: TickerMode(
              enabled: a == _shown,
              // Its covers fly nowhere, its fields take no keyboard.
              child: HeroMode(
                enabled: a == _shown,
                child: ExcludeFocus(
                  excluding: a != _shown,
                  child: SettledFade(
                    opacity: a == _shown ? _in : kAlwaysCompleteAnimation,
                    child: RepaintBoundary(
                      child: FixedLook(
                        ambiente: a,
                        child: a == Ambiente.tsuki
                            ? widget.tsuki
                            : widget.sunny,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
    ],
  );
}
