import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';

/// One screen per ambiente in the same place (a tab of the nav bar): Tsuki's
/// or Sunny's, crossfading when the switch turns. Only the one shown is
/// kept once the fade ends.
///
/// A tab you aren't looking at doesn't build the other world's screen when
/// the switch turns (that would land on the sky's opening, the busiest
/// frames): it waits until you open it.
class PorAmbiente extends StatefulWidget {
  const PorAmbiente({super.key, required this.tsuki, required this.sunny});

  final Widget tsuki;
  final Widget sunny;

  @override
  State<PorAmbiente> createState() => _PorAmbienteState();
}

class _PorAmbienteState extends State<PorAmbiente> {
  Ambiente? _shown;

  @override
  Widget build(BuildContext context) {
    final a = AmbientScope.of(context);
    // Tabs out of sight have their tickers off (go_router's shell).
    final visible = TickerMode.valuesOf(context).enabled;
    if (_shown == null || visible) _shown = a;
    final shown = _shown!;
    return AnimatedSwitcher(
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
