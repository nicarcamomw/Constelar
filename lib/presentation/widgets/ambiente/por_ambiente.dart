import 'package:flutter/widgets.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';

/// One screen per ambiente in the same place (a tab of the nav bar): Tsuki's
/// or Sunny's, crossfading when the switch turns. Only the one shown is
/// kept once the fade ends.
class PorAmbiente extends StatelessWidget {
  const PorAmbiente({super.key, required this.tsuki, required this.sunny});

  final Widget tsuki;
  final Widget sunny;

  @override
  Widget build(BuildContext context) {
    final a = AmbientScope.of(context);
    return AnimatedSwitcher(
      duration: AppMotion.slow,
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      child: KeyedSubtree(
        key: ValueKey(a),
        child: a == Ambiente.tsuki ? tsuki : sunny,
      ),
    );
  }
}
