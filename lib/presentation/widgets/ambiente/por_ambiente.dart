import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../settled_fade.dart';

/// One screen per ambiente in the same place (a tab of the nav bar): Tsuki's
/// or Sunny's, crossfading when the switch turns. Only the one shown is
/// kept once the fade ends.
///
/// A tab you aren't looking at hears of the switch only a moment later (see
/// AmbientHold), once the sky has opened: then it builds the other world's
/// screen at once, without a fade nobody would see, so opening the tab
/// shows it already there.
class PorAmbiente extends StatefulWidget {
  const PorAmbiente({super.key, required this.tsuki, required this.sunny});

  final Widget tsuki;
  final Widget sunny;

  @override
  State<PorAmbiente> createState() => _PorAmbienteState();
}

class _PorAmbienteState extends State<PorAmbiente> {
  Ambiente? _shown;

  /// Bumped at a change out of sight: a new switcher, holding only the new
  /// screen, instead of an old one fading out that would wait to be seen.
  var _quiet = 0;

  /// Whether it's in sight, heard without depending on it: coming in or
  /// out of sight rebuilds nothing.
  ValueListenable<TickerModeData>? _sight;

  /// Just come into sight, on this frame: a change heard now is the one
  /// held while it was away (see AmbientHold), and is quiet too: a fade
  /// would show the other world's screen leaving.
  var _arriving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sight = TickerMode.getValuesNotifier(context);
    if (identical(sight, _sight)) return;
    _sight?.removeListener(_heard);
    _sight = sight..addListener(_heard);
  }

  void _heard() {
    if (!_sight!.value.enabled || _arriving) return;
    _arriving = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _arriving = false)
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _sight?.removeListener(_heard);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AmbientScope.of(context);
    // Tabs out of sight have their tickers off (go_router's shell).
    final visible = _sight!.value.enabled;
    if (_shown != null && _shown != a && (!visible || _arriving)) _quiet++;
    final shown = _shown = a;
    return AnimatedSwitcher(
      transitionBuilder: SettledFade.switching,
      key: ValueKey(_quiet),
      duration: AppMotion.slow,
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      child: KeyedSubtree(
        key: ValueKey(shown),
        child: shown == Ambiente.tsuki ? widget.tsuki : widget.sunny,
      ),
    );
  }
}
