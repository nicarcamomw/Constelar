import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../l10n/l10n.dart';
import '../../state/lore_providers.dart';
import '../glass/glass.dart';
import 'usurpador_visuals.dart';

/// A trophy: the Usurpador standing in its light, or its silhouette.
class TrophyTile extends ConsumerWidget {
  const TrophyTile({
    super.key,
    required this.usurpador,
    required this.unlocked,
    required this.progress,
    this.compact = false,
    this.epithetLines = 2,
  });
  final Usurpador usurpador;
  final bool unlocked;
  final double progress;

  /// Smaller type, for three to a row.
  final bool compact;

  /// How many lines what they're called has: three where tiles are narrow.
  final int epithetLines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = usurpador;
    final lore = loreOf(context, ref);
    final c = u.rarity.color;
    return GlassCard(
      tint: unlocked ? c : null,
      glow: unlocked ? 0.5 : 0,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      onTap: () => context.push('/usurpador/${u.id}'),
      child: Column(
        children: [
          Align(alignment: Alignment.topRight, child: RarityBadge(u.rarity)),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  PedestalLight(
                    color: c,
                    width: box.maxWidth,
                    strength: unlocked ? 1 : 0.35,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: UsurpadorFigure(
                      usurpador: u,
                      unlocked: unlocked,
                      height: box.maxHeight - 6,
                      heroTag: 'usurpador-${u.id}',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              unlocked ? lore.name(u) : '???',
              maxLines: 1,
              style: AppFonts.ui(
                size: compact ? AppFontSize.body : AppFontSize.title,
                weight: FontWeight.w600,
              ),
            ),
          ),
          // The same room on every tile, so the figures stand level.
          SizedBox(
            height:
                MediaQuery.textScalerOf(context).scale(AppFontSize.caption) *
                    1.25 *
                    epithetLines +
                1,
            child: Text(
              unlocked
                  ? lore.epithet(u)
                  : context.l.revealedPct((progress * 100).floor()),
              maxLines: epithetLines,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                height: 1.25,
                color: unlocked ? c : AppColors.lunaFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the next Usurpadores will stand.
class ComingTile extends StatelessWidget {
  const ComingTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0x26BFD6FF)),
      ),
      // Taller only when big letters need it.
      constraints: const BoxConstraints(minHeight: 140),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.emoji_events_outlined,
            size: 34,
            color: AppColors.lunaFaint,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            context.l.moreUsurpadores,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: AppColors.lunaFaint,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
