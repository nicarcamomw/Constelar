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

/// The whole trophy case, by rarity: the gods of Seron first, three to a
/// row (more on a wide screen). The grid builds as it scrolls, so 32 figures cost what's on screen.
class UsurpadoresScreen extends ConsumerWidget {
  const UsurpadoresScreen({super.key});

  /// About how wide a trophy stands where more than three fit.
  static const _tile = 160.0;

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
                      childAspectRatio: 0.52,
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
                sliver: const SliverToBoxAdapter(
                  child: SizedBox(height: 140, child: ComingTile()),
                ),
              ),
            ],
          ),
          const TopScrim(),
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.page,
            right: AppSpacing.page,
            child: Row(
              children: [
                GlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: context.l.back,
                  onTap: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    context.l.usurpadoresTrophies,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.display(size: AppFontSize.headline),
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
