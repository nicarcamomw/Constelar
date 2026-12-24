import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/boveda.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sliver_by_width.dart';
import 'boveda_sheet.dart';
import '../../widgets/pressable.dart';

/// One Bóveda, open: its worlds, still, to look at.
class BovedaScreen extends ConsumerWidget {
  const BovedaScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boveda = ref.watch(bovedaProvider(id));
    final games = ref.watch(bovedaGamesProvider(id));
    final l = context.l;

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 67),
          if (boveda != null)
            CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    MediaQuery.paddingOf(context).top + 76,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        l.bovedasTitle.toUpperCase(),
                        style: AppFonts.label(color: AppColors.seron),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        boveda.name,
                        style: AppFonts.display(size: AppFontSize.display),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Text(
                            l.bovedaWorlds(games.length),
                            style: AppFonts.ui(color: AppColors.lunaDim),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          _Visibility(boveda: boveda),
                        ],
                      ),
                      if (games.isEmpty) ...[
                        const SizedBox(height: AppSpacing.xl),
                        GlassCard(
                          child: Text(
                            l.bovedaEmpty,
                            style: AppFonts.ui(
                              color: AppColors.lunaDim,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
                  ),
                  sliver: SliverByWidth(
                    builder: (context, width) => SliverGrid.builder(
                      itemCount: games.length,
                      gridDelegate: bovedaGrid(context, width),
                      itemBuilder: (context, i) {
                        final g = games[i];
                        return Pressable(
                          radius: AppRadius.chip,
                          onTap: () => context.push('/juego/${g.id}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LayoutBuilder(
                                builder: (context, c) =>
                                    GameCover(game: g, width: c.maxWidth),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                g.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.ui(
                                  size: AppFontSize.caption,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ).animate(delay: (30 * i).ms).fadeIn();
                      },
                    ),
                  ),
                ),
              ],
            ),
          if (boveda == null && ref.watch(bovedasProvider).hasValue)
            const GoneNote(),
          const TopScrim(firm: true),
          ScreenTopBar(
            title: boveda?.name ?? '',
            onceScrolled: true,
            actions: [
              if (boveda != null)
                GlassIconButton(
                  icon: Icons.more_horiz_rounded,
                  tooltip: l.moreOptions,
                  onTap: () => _options(context, ref, boveda),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _options(
    BuildContext context,
    WidgetRef ref,
    Boveda boveda,
  ) async {
    final l = context.l;
    final picked = await showGlassSheet<int>(
      context,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(
                boveda.isPublic
                    ? Icons.lock_outline_rounded
                    : Icons.public_rounded,
                color: AppColors.seron,
              ),
              title: Text(
                boveda.isPublic ? l.bovedaMakePrivate : l.bovedaMakePublic,
                style: AppFonts.ui(),
              ),
              subtitle: Text(
                boveda.isPublic ? l.bovedaPrivateHint : l.bovedaPublicHint,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
              onTap: () => Navigator.pop(context, 2),
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded, color: AppColors.seron),
              title: Text(l.rename, style: AppFonts.ui()),
              onTap: () => Navigator.pop(context, 0),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFFF8A9A),
              ),
              title: Text(l.bovedaDelete, style: AppFonts.ui()),
              onTap: () => Navigator.pop(context, 1),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    final actions = ref.read(bovedaActionsProvider);
    if (picked == 2) {
      await actions.setPublic(boveda, !boveda.isPublic);
    } else if (picked == 0) {
      final name = await showBovedaNameSheet(context, initial: boveda.name);
      if (name != null) await actions.rename(boveda, name);
    } else if (picked == 1) {
      final ok = await showGlassConfirm(
        context,
        title: l.bovedaDeleteTitle(boveda.name),
        message: l.bovedaDeleteBody,
        confirm: l.remove,
        confirmColor: const Color(0xFFFF8A9A),
      );
      if (!ok || !context.mounted) return;
      await actions.delete(boveda);
      if (!context.mounted) return;
      Navigator.pop(context);
      showGlassSnack(
        context,
        l.bovedaDeleted(boveda.name),
        icon: Icons.delete_outline_rounded,
        action: l.undo,
        onAction: () => actions.restore(boveda),
      );
    }
  }
}

/// A vault's worlds in a grid [width] wide: a cover each, and room under it
/// for two lines of its name at any text size.
SliverGridDelegate bovedaGrid(BuildContext context, double width) {
  const most = 130.0;
  final cols = math.max(
    1,
    ((width + AppSpacing.md) / (most + AppSpacing.md)).ceil(),
  );
  final tile = (width - (cols - 1) * AppSpacing.md) / cols;
  final letters = MediaQuery.textScalerOf(context).scale(AppFontSize.caption);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: cols,
    mainAxisSpacing: AppSpacing.lg,
    crossAxisSpacing: AppSpacing.md,
    mainAxisExtent:
        tile / kCoverAspect + AppSpacing.xs + math.max(56, letters * 1.5 * 2),
  );
}

/// Public or private, at a glance; a tap switches it.
class _Visibility extends ConsumerWidget {
  const _Visibility({required this.boveda});
  final Boveda boveda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final open = boveda.isPublic;
    final color = open ? AppColors.seron : AppColors.lunaDim;
    return Tooltip(
      message: open ? l.bovedaPublicHint : l.bovedaPrivateHint,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: () => ref.read(bovedaActionsProvider).setPublic(boveda, !open),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: color.withValues(alpha: 0.12),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                open ? Icons.public_rounded : Icons.lock_outline_rounded,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                open ? l.bovedaPublic : l.bovedaPrivate,
                style: AppFonts.ui(size: AppFontSize.caption, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
