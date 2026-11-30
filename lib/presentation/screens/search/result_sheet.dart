import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../state/library_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import 'search_screen.dart';
import '../../../l10n/l10n.dart';

/// [similar] offers to open the game's Madriguera (off when already in one).
Future<void> showResultSheet(
  BuildContext context,
  GameResult result, {
  bool similar = true,
}) => showGlassSheet(
  context,
  builder: (_) => ResultSheet(result: result, similar: similar),
);

/// A game from IGDB, up close, with the buttons to bring it home.
class ResultSheet extends ConsumerStatefulWidget {
  const ResultSheet({super.key, required this.result, this.similar = true});
  final GameResult result;
  final bool similar;

  @override
  ConsumerState<ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends ConsumerState<ResultSheet> {
  late String? _platform = widget.result.platforms.length == 1
      ? widget.result.platforms.single
      : null;
  bool _expanded = false;

  Future<void> _add(GameStatus status) async {
    final game = await ref
        .read(libraryActionsProvider)
        .addFromResult(widget.result, status: status, platform: _platform);
    if (!mounted) return;
    Navigator.pop(context);
    showGlassSnack(
      context,
      context.l.addedWithLore(game.title, context.l.statusLore(status)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final owned = ref.watch(libraryByIgdbProvider)[r.id];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ResultCover(result: r, width: 104),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.name,
                      style: AppFonts.display(size: AppFontSize.titleLg + 1),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      [
                        if (r.year != null) '${r.year}',
                        ...r.platforms.take(3).map(context.l.platform),
                      ].join(' · '),
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                    if (r.rating != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      _RatingBadge(rating: r.rating!),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (r.genres.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs + 2,
              children: [
                for (final g in r.genres)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      color: AppColors.astral.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.astral.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      context.l.genre(g),
                      style: AppFonts.ui(size: AppFontSize.caption),
                    ),
                  ),
              ],
            ),
          ],
          if (r.summary != null) ...[
            const SizedBox(height: AppSpacing.lg),
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: AnimatedSize(
                duration: AppMotion.normal,
                alignment: Alignment.topCenter,
                child: Text(
                  r.summary!,
                  maxLines: _expanded ? null : 3,
                  overflow: _expanded ? null : TextOverflow.ellipsis,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.45),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (owned != null) ...[
            GlassCard(
              tint: owned.status.color,
              glow: 0.4,
              onTap: () {
                Navigator.pop(context);
                context.push('/juego/${owned.id}');
              },
              child: Row(
                children: [
                  Icon(owned.status.icon, color: owned.status.color),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      context.l.alreadyInLibrary(
                        context.l.status(owned.status),
                      ),
                      style: AppFonts.ui(
                        size: AppFontSize.bodyLg,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.lunaFaint,
                  ),
                ],
              ),
            ),
          ] else ...[
            if (r.platforms.length > 1) ...[
              SectionLabel(context.l.whereDoYouPlay),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final p in r.platforms)
                    GlassChip(
                      label: context.l.platform(p),
                      selected: _platform == p,
                      onTap: () =>
                          setState(() => _platform = _platform == p ? null : p),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
            Center(
              child: SeronButton(
                label: context.l.imPlayingIt,
                icon: Icons.sports_esports_rounded,
                onPressed: () => _add(GameStatus.jugando),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                for (final s in [
                  GameStatus.pendiente,
                  GameStatus.terminado,
                  GameStatus.completo,
                ]) ...[
                  if (s != GameStatus.pendiente)
                    const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                        horizontal: AppSpacing.xs,
                      ),
                      radius: AppRadius.card - 6,
                      onTap: () => _add(s),
                      child: Column(
                        children: [
                          Icon(s.icon, size: 18, color: s.color),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            context.l.status(s),
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (widget.similar) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.pop(context);
                  router.push('/madriguera', extra: widget.result);
                },
                icon: const Icon(
                  Icons.hub_rounded,
                  size: 18,
                  color: AppColors.astral,
                ),
                label: Text(
                  context.l.seeSimilar,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
              ),
            ),
          ],
          if (igdbProxyUrl.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              context.l.igdbCredit,
              textAlign: TextAlign.center,
              style: AppFonts.ui(
                size: AppFontSize.micro,
                color: AppColors.lunaFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) {
    final c = rating >= 85
        ? AppColors.completo
        : (rating >= 70 ? AppColors.terminado : AppColors.lunaDim);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: c.withValues(alpha: 0.12),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 14, color: c),
          const SizedBox(width: 4),
          Text(
            '$rating',
            style: AppFonts.ui(
              size: AppFontSize.caption,
              color: c,
              weight: FontWeight.w700,
            ),
          ),
          Text(
            ' / 100',
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
      ),
    );
  }
}
