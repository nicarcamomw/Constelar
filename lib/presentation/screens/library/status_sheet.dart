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

/// Quick status change from a long-press on a game, and below the
/// statuses, whether the Controller has it (bought).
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
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Divider(height: 1, color: AppGlass.rimFaint),
          ),
          _OptionRow(
            icon: Icons.shopping_bag_rounded,
            color: AppColors.comprado,
            title: context.l.ownedOn,
            lore: context.l.ownedLore,
            selected: game.owned,
            toggle: true,
            onTap: () {
              HapticFeedback.lightImpact();
              actions.update(game.copyWith(owned: !game.owned));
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
  Widget build(BuildContext context) => _OptionRow(
    icon: status.icon,
    color: status.color,
    title: context.l.status(status),
    lore: context.l.statusLore(status),
    selected: selected,
    onTap: onTap,
  );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.lore,
    required this.selected,
    required this.onTap,
    this.toggle = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String lore;
  final bool selected;
  final VoidCallback onTap;

  /// On or off by itself (not one choice among others).
  final bool toggle;

  @override
  Widget build(BuildContext context) {
    final c = color;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        button: true,
        selected: toggle ? null : selected,
        toggled: toggle ? selected : null,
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
                  color: selected
                      ? c.withValues(alpha: 0.5)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: c),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppFonts.ui(
                            size: AppFontSize.bodyLg,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          lore,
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
      ),
    );
  }
}
