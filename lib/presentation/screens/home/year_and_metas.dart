import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../state/live_watch.dart';
import '../../widgets/even_row.dart';
import '../metas/metas_card.dart';
import '../year/year_card.dart';

/// Tu año and its goals side by side on Inicio, when both have something to
/// show and there's room for their words; else each on its own line.
class YearAndMetas extends ConsumerWidget {
  const YearAndMetas({
    super.key,
    required this.ambiente,
    required this.yearFirst,
  });

  final Ambiente ambiente;
  final bool yearFirst;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glance = ref.watchLive(yearOnHomeProvider);
    final (:year, :goals, :asks) = ref.watchLive(metasOnHomeProvider(ambiente));
    List<Widget> inOrder(Widget year, Widget metas) =>
        yearFirst ? [year, metas] : [metas, year];
    // With big letters half a line is too little for either.
    final room = MediaQuery.textScalerOf(context).scale(10) <= 12;
    if (glance == null || !room || (goals.isEmpty && asks == null)) {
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
