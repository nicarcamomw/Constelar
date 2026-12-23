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
              _WithMenuIcon(
                phase == SyncPhase.signedOut || phase == SyncPhase.failed
                    ? '${l.bovedasPublicNote} ${l.bovedaNeedsAccount}'
                    : l.bovedasPublicNote,
              ),
              const SizedBox(height: AppSpacing.md),
              if (bovedas.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: BovedasEmpty(
                    icon: Icons.inventory_2_outlined,
                    text: l.bovedasEmpty,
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
          const TopScrim(firm: true),
          ScreenTopBar(title: l.bovedasTitle),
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
          // Who sees it, at a glance: the open ones in color.
          Tooltip(
            message: boveda.isPublic
                ? context.l.bovedaPublic
                : context.l.bovedaPrivate,
            child: Icon(
              boveda.isPublic
                  ? Icons.public_rounded
                  : Icons.lock_outline_rounded,
              size: 18,
              color: boveda.isPublic ? AppColors.seron : AppColors.lunaFaint,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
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

/// The note with the menu's own icon where it names it, not a character
/// standing in for it.
class _WithMenuIcon extends StatelessWidget {
  const _WithMenuIcon(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.ui(color: AppColors.lunaDim, height: 1.4);
    final parts = text.split('⋯');
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0)
              const WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: AppColors.luna,
                ),
              ),
            TextSpan(text: part),
          ],
        ],
      ),
    );
  }
}

/// Nothing here yet: its icon over a line, quiet, centered.
class BovedasEmpty extends StatelessWidget {
  const BovedasEmpty({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 32, color: AppColors.lunaFaint),
        const SizedBox(height: AppSpacing.sm),
        Text(
          text,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaDim),
        ),
      ],
    ),
  );
}
