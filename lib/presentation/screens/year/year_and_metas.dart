import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../state/live_watch.dart';
import '../../state/year_providers.dart';
import '../../widgets/even_row.dart';
import '../metas/metas_card.dart';
import 'year_card.dart';

/// Tu año and its goals side by side, when both have something to show and
/// there's room for their words; else each on its own line. On Inicio only in
/// their season; in the profile [always].
class YearAndMetas extends ConsumerWidget {
  const YearAndMetas({
    super.key,
    required this.ambiente,
    this.yearFirst = true,
    this.always = false,
  });

  final Ambiente ambiente;
  final bool yearFirst;
  final bool always;

  /// With big letters half a line is too little for either.
  static bool _room(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) <= 12;

  Widget _always(BuildContext context, WidgetRef ref) {
    final glance = ref.watch(yearGlanceProvider);
    final (:year, :goals, asks: _) = ref.watch(metasOnHomeProvider(ambiente));
    if (glance == null || glance.empty || !_room(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const YearCard(),
          MetasCard(ambiente: ambiente, always: true),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: EvenRow(
        gap: AppSpacing.sm,
        children: [
          YearTile(glance),
          goals.isEmpty
              ? MetasDoor(year: year)
              : MetasTile(year: year, goals: goals),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (always) return _always(context, ref);
    final glance = ref.watchLive(yearOnHomeProvider);
    final (:year, :goals, :asks) = ref.watchLive(metasOnHomeProvider(ambiente));
    List<Widget> inOrder(Widget year, Widget metas) =>
        yearFirst ? [year, metas] : [metas, year];
    if (glance == null || !_room(context) || (goals.isEmpty && asks == null)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: inOrder(
          const YearCard(onlyInSeason: true),
          MetasCard(ambiente: ambiente),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EvenRow(
          gap: AppSpacing.sm,
          children: inOrder(
            YearTile(glance),
            goals.isEmpty
                ? MetasAsk(ambiente: ambiente, year: asks!, tile: true)
                : MetasTile(year: year, goals: goals),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        // This year's goals and the next one's invitation, both.
        if (goals.isNotEmpty && asks != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: MetasAsk(ambiente: ambiente, year: asks),
          ),
      ],
    );
  }
}
