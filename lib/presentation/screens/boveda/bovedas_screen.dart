import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/boveda.dart';
import '../../../domain/entities/game.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../state/cloud_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import 'boveda_sheet.dart';

/// Every Bóveda: rooms where time stands still, each with its worlds.
class BovedasScreen extends ConsumerWidget {
  const BovedasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bovedas = ref.watch(bovedasProvider).value ?? const <Boveda>[];
    final phase = ref.watch(syncControllerProvider).phase;
    final l = context.l;

    Future<void> create() async {
      final name = await showBovedaNameSheet(context);
      if (name != null) await ref.read(bovedaActionsProvider).create(name);
    }

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 61),
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              MediaQuery.paddingOf(context).top + 76,
              AppSpacing.page,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            ),
            children: [
              Text(
                l.bovedasTitle,
                style: AppFonts.display(size: AppFontSize.display),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l.bovedasIntro,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.5),
              ),
              const SizedBox(height: AppSpacing.lg),
              GlassCard(
                tint: AppColors.seron,
                glow: 0.4,
                onTap: () => context.push('/bovedas/publicas'),
                child: Row(
                  children: [
                    const Icon(Icons.public_rounded, color: AppColors.seron),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.bovedasExplore,
                            style: AppFonts.ui(
                              size: AppFontSize.title,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l.bovedasExploreHint,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.lunaFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.lunaFaint,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(l.bovedasOpen.toUpperCase(), style: AppFonts.label()),
              const SizedBox(height: AppSpacing.xs),
              Text(
                phase == SyncPhase.signedOut || phase == SyncPhase.failed
                    ? '${l.bovedasPublicNote} ${l.bovedaNeedsAccount}'
                    : l.bovedasPublicNote,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (bovedas.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: Text(
                    l.bovedasEmpty,
                    style: AppFonts.ui(color: AppColors.lunaFaint),
                  ),
                ),
              for (final (i, b) in bovedas.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: BovedaTile(boveda: b)
                      .animate(delay: (40 * i).ms)
                      .fadeIn(duration: AppMotion.slow),
                ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: SeronButton(
                  label: l.bovedaNew,
                  icon: Icons.add_rounded,
                  onPressed: create,
                ),
              ),
            ],
          ),
          const TopScrim(),
          Positioned(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            left: AppSpacing.page,
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: l.back,
              onTap: () => Navigator.maybePop(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// A Bóveda in a list: a few of its covers, its name and how many worlds.
class BovedaTile extends ConsumerWidget {
  const BovedaTile({super.key, required this.boveda});
  final Boveda boveda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(bovedaGamesProvider(boveda.id));
    return GlassCard(
      onTap: () => context.push('/boveda/${boveda.id}'),
      child: Row(
        children: [
          _Covers(games: games.take(3).toList()),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  boveda.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.title,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.l.bovedaWorlds(games.length),
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                  ),
                ),
              ],
            ),
          ),
          if (!boveda.isPublic) ...[
            Tooltip(
              message: context.l.bovedaPrivate,
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
        ],
      ),
    );
  }
}

/// Up to three covers fanned out, or an empty room's door.
class _Covers extends StatelessWidget {
  const _Covers({required this.games});
  final List<Game> games;

  static const _w = 46.0;

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) {
      return Container(
        width: _w,
        height: _w / kCoverAspect,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(color: const Color(0x33BFD6FF)),
          color: AppColors.seron.withValues(alpha: 0.06),
        ),
        child: const Icon(
          Icons.inventory_2_outlined,
          color: AppColors.lunaFaint,
        ),
      );
    }
    return SizedBox(
      width: _w + 12.0 * (games.length - 1),
      height: _w / kCoverAspect,
      child: Stack(
        children: [
          for (final (i, g) in games.reversed.indexed)
            Positioned(
              left: (games.length - 1 - i) * 12.0,
              child: GameCover(game: g, width: _w),
            ),
        ],
      ),
    );
  }
}
