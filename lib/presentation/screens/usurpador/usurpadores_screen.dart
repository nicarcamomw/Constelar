import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/usurpadores/usurpador.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/seron_providers.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sliver_by_width.dart';
import '../../widgets/usurpador/trophy_tile.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';

import 'package:go_router/go_router.dart';

import '../../../domain/usurpadores/requirement.dart';
import '../../widgets/glass/glass.dart';

/// The whole trophy case, by rarity: the gods of Seron first, three to a
/// row (more on a wide screen). The grid builds as it scrolls, so 32 figures cost what's on screen.
class UsurpadoresScreen extends ConsumerWidget {
  const UsurpadoresScreen({super.key});

  /// About how wide a trophy stands where more than three fit.
  static const _tile = 160.0;

  /// A tile's width to its height, at [width] of page: the figure as it's
  /// drawn best, and under it room for what they're called in three lines,
  /// at any text size.
  static double _shape(BuildContext context, double width) {
    final across = math.max(3, width ~/ _tile);
    final tile = (width - AppSpacing.sm * (across - 1)) / across;
    const line = AppFontSize.caption * 1.25;
    final letters = MediaQuery.textScalerOf(context).scale(line) * 3;
    return tile / (tile / 0.52 + letters - line * 2);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earned = ref.watch(earnedByIdProvider);
    final progress = ref.watch(controllerProgressProvider);
    final total = UsurpadorCatalog.all
        .where((u) => earned.containsKey(u.id))
        .length;

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 71),
          CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  MediaQuery.paddingOf(context).top + 72,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$total / ${UsurpadorCatalog.all.length}',
                        style: AppFonts.display(size: AppFontSize.display),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        context.l.vitrinaIntro,
                        style: AppFonts.ui(
                          color: AppColors.lunaDim,
                          height: 1.4,
                        ),
                      ),
                      if (progress != null)
                        ?_Nearest.of(earned.keys.toSet(), progress),
                    ],
                  ),
                ),
              ),
              for (final rarity in [
                Rarity.ul,
                Rarity.ssr,
                Rarity.sr,
                Rarity.r,
              ]) ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xl,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        // All the room but the count's, which stays at the
                        // right edge however short the badge is.
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: RarityBadge(rarity, long: true),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          '${UsurpadorCatalog.all.where((u) => u.rarity == rarity && earned.containsKey(u.id)).length}'
                          ' / ${UsurpadorCatalog.all.where((u) => u.rarity == rarity).length}',
                          style: AppFonts.label(color: rarity.color),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  sliver: SliverByWidth(
                    builder: (context, width) => SliverGrid.count(
                      crossAxisCount: math.max(3, width ~/ _tile),
                      mainAxisSpacing: AppSpacing.sm,
                      crossAxisSpacing: AppSpacing.sm,
                      childAspectRatio: _shape(context, width),
                      children: [
                        for (final u in UsurpadorCatalog.all.where(
                          (u) => u.rarity == rarity,
                        ))
                          TrophyTile(
                            usurpador: u,
                            unlocked: earned.containsKey(u.id),
                            progress: progress == null
                                ? 0
                                : u.progress(progress),
                            compact: true,
                            epithetLines: 3,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xl,
                  AppSpacing.page,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
                ),
                sliver: const SliverToBoxAdapter(child: ComingTile()),
              ),
            ],
          ),
          const TopScrim(firm: true),
          ScreenTopBar(
            title: context.l.usurpadoresTitle,
            actions: [
              GlassIconButton(
                icon: Icons.hub_outlined,
                tooltip: context.l.lazosMap,
                onTap: () => context.push('/lazos'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The hidden one that's nearest to showing itself, and the step it still
/// asks for: the case says where to go next, not only what's missing.
class _Nearest extends StatelessWidget {
  const _Nearest(this.usurpador, this.progress);

  final Usurpador usurpador;
  final ControllerProgress progress;

  /// Null with nothing hidden and under way.
  static Widget? of(Set<String> earned, ControllerProgress progress) {
    Usurpador? best;
    var most = 0.0;
    for (final u in UsurpadorCatalog.all) {
      if (earned.contains(u.id)) continue;
      final p = u.progress(progress);
      // Done but not yet revealed is already on its way: not "near".
      if (p >= 1 || p <= most) continue;
      best = u;
      most = p;
    }
    return best == null ? null : _Nearest(best, progress);
  }

  @override
  Widget build(BuildContext context) {
    final u = usurpador;
    final l = context.l;
    final pct = (u.progress(progress) * 100).floor();
    final step = u.requirements.where((r) => !r.isMet(progress)).firstOrNull;
    final unit = step?.kind.isEnergy ?? false ? formatSeron : (int n) => '$n';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: GlassCard(
        tint: u.rarity.color,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        onTap: () => context.push('/usurpador/${u.id}'),
        child: Row(
          children: [
            UsurpadorFigure(usurpador: u, unlocked: false, height: 76),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.vitrinaNearest.toUpperCase(),
                    maxLines: 2,
                    style: AppFonts.label(color: u.rarity.color),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RarityBadge(u.rarity),
                      Text(
                        l.revealedPct(pct),
                        style: AppFonts.ui(
                          weight: FontWeight.w600,
                          color: AppColors.luna,
                        ),
                      ),
                    ],
                  ),
                  if (step != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${l.requirement(step)} · '
                      '${unit(math.min(step.current(progress), step.target))}'
                      ' / ${unit(step.target)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GlowProgress(
                      value: step.progress(progress),
                      color: u.rarity.color,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
          ],
        ),
      ),
    );
  }
}
