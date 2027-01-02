import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../domain/logic/hallazgos.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/unfold.dart';
import 'camino_card.dart';

/// The page of all there's to find in a game.
String hallazgosRoute(Game game) => '/juego/${game.id}/hallazgos';

extension HallazgoNames on AppLocalizations {
  String hallazgo(HallazgoKind kind) => switch (kind) {
    HallazgoKind.coleccionable => hallazgosItems,
    HallazgoKind.jefe => hallazgosBosses,
    HallazgoKind.finale => hallazgosEnds,
  };
}

IconData hallazgoIcon(HallazgoKind kind) => switch (kind) {
  HallazgoKind.coleccionable => Icons.diamond_outlined,
  HallazgoKind.jefe => Icons.local_fire_department_outlined,
  HallazgoKind.finale => Icons.flag_outlined,
};

/// What there's to find in a game, on its ficha: how many of each kind are
/// theirs. Nothing at all while its guide doesn't know of any.
class HallazgosSection extends ConsumerWidget {
  const HallazgosSection({super.key, required this.game, required this.kept});
  final Game game;
  final bool kept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lived =
        kept &&
        (game.status == GameStatus.jugando ||
            game.status.isStar ||
            game.hallados.isNotEmpty);
    final guide = lived ? guideOf(ref, game, watch: true) : null;
    final open = guide != null && guide.finds.isNotEmpty;
    return Unfold(
      open: open,
      child: open
          ? Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: HallazgosCard(standing: HallazgosStanding(game, guide)),
            )
          : null,
    );
  }
}

class HallazgosCard extends StatelessWidget {
  const HallazgosCard({super.key, required this.standing});
  final HallazgosStanding standing;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = standing;
    final color = CoverTone.of(context, AppColors.seron);
    return GlassCard(
      onTap: () => GoRouter.maybeOf(context)?.push(hallazgosRoute(s.game)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.hallazgosTitle.toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final MapEntry(key: kind, value: (have, all))
              in s.counts.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(hallazgoIcon(kind), size: 20, color: color),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l.hallazgo(kind),
                                style: AppFonts.ui(weight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              l.logrosOf(have, all),
                              style: AppFonts.ui(
                                size: AppFontSize.caption,
                                color: AppColors.lunaDim,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        HallazgoBar(value: have / all, color: color),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// How many of them are theirs, as a line that fills.
class HallazgoBar extends StatelessWidget {
  const HallazgoBar({super.key, required this.value, required this.color});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: AppMotion.slow,
      curve: AppMotion.enter,
      builder: (context, v, _) => LinearProgressIndicator(
        value: v,
        minHeight: 4,
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        backgroundColor: AppColors.luna.withValues(alpha: 0.08),
      ),
    ),
  );
}
