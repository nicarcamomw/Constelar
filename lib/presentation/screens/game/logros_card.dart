import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_guide.dart';
import '../../../domain/logic/logros.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/cover_tone.dart';
import '../../widgets/game/logro_row.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/unfold.dart';

/// The page of all of a game's achievements.
String logrosRoute(Game game) => '/juego/${game.id}/logros';

/// A game's achievements on its ficha: how many are theirs, and the ones to
/// go for now. Nothing at all while its guide isn't known.
class LogrosSection extends ConsumerWidget {
  const LogrosSection({super.key, required this.game, required this.kept});
  final Game game;
  final bool kept;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lived =
        kept &&
        (game.status == GameStatus.jugando ||
            game.status.isStar ||
            game.logros.isNotEmpty);
    if (lived && !LogrosList.any(game.platform)) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: _None(game: game),
      );
    }
    final igdbId = game.igdbId;
    final guide = lived && igdbId != null
        ? ref.watch(gameGuideProvider(igdbId)).value
        : null;
    final standing = guide == null ? null : LogrosStanding(game, guide);
    final open = standing != null && standing.total > 0;
    return Unfold(
      open: open,
      child: open
          ? Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: LogrosCard(standing: standing),
            )
          : null,
    );
  }
}

/// Its platform has no achievements: said, and nothing else.
class _None extends StatelessWidget {
  const _None({required this.game});
  final Game game;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.logrosTitle.toUpperCase(), style: AppFonts.label()),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l.logrosNone(l.platform(game.platform!)),
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
        ],
      ),
    );
  }
}

class LogrosCard extends ConsumerWidget {
  const LogrosCard({super.key, required this.standing});
  final LogrosStanding standing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final s = standing;
    final color = CoverTone.of(context, AppColors.seron);
    final next = s.next();
    void open() => GoRouter.maybeOf(context)?.push(logrosRoute(s.game));
    return GlassCard(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (s.list.trophies ? l.logrosTrophies : l.logrosTitle)
                      .toUpperCase(),
                  style: AppFonts.label(),
                ),
              ),
              Text(
                l.logrosOf(s.have, s.total),
                style: AppFonts.ui(
                  size: AppFontSize.body,
                  weight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: s.have / s.total),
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
          ),
          if (s.tiers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            LogroTiers(s.tiers),
          ],
          if (next.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l.logrosHere,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
            for (final logro in next)
              LogroRow(
                key: ValueKey(logro.id),
                logro: logro,
                at: null,
                veiled: false,
                now: ref.watch(todayProvider),
                onReveal: () {},
                onMark: (_) => markLogro(ref, s.game, logro.id, true),
              ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: Text(
              l.logrosAll(s.list.all.length),
              style: AppFonts.ui(weight: FontWeight.w600, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// [id] got today, or not got after all.
Future<void> markLogro(WidgetRef ref, Game game, String id, bool got) => ref
    .read(libraryActionsProvider)
    .edit(
      game.id,
      (g) => g.withLogro(id, got ? ref.read(clockProvider)() : null),
    );
