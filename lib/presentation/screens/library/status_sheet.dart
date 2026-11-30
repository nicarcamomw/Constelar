import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../state/library_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../../l10n/l10n.dart';

/// Quick status change from a long-press on a game.
Future<void> showStatusSheet(BuildContext context, WidgetRef ref, Game game) {
  HapticFeedback.mediumImpact();
  final actions = ref.read(libraryActionsProvider);
  return showGlassSheet(
    context,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GameCover(game: game, width: 40),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  game.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.titleLg,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final s in GameStatus.values)
            StatusOption(
              status: s,
              selected: s == game.status,
              onTap: () {
                actions.setStatus(game, s);
                Navigator.pop(context);
              },
            ),
        ],
      ),
    ),
  );
}

/// A row to pick a status: icon, name and what it means in Constelar.
class StatusOption extends StatelessWidget {
  const StatusOption({
    super.key,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final GameStatus status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = status.color;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card - 6),
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card - 6),
              color: selected ? c.withValues(alpha: 0.14) : null,
              border: Border.all(
                color: selected ? c.withValues(alpha: 0.5) : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(status.icon, size: 20, color: c),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l.status(status),
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        context.l.statusLore(status),
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected) Icon(Icons.check_rounded, size: 18, color: c),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
