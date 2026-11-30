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
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/sky/starfield.dart';
import 'boveda_sheet.dart';

/// One Bóveda, open: its worlds, still, to look at.
class BovedaScreen extends ConsumerWidget {
  const BovedaScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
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
                    media.padding.top + 76,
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
                      Text(
                        l.bovedaWorlds(games.length),
                        style: AppFonts.ui(color: AppColors.lunaDim),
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
                    media.padding.bottom + AppSpacing.xxl,
                  ),
                  sliver: SliverGrid.builder(
                    itemCount: games.length,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 130,
                          mainAxisSpacing: AppSpacing.lg,
                          crossAxisSpacing: AppSpacing.md,
                          childAspectRatio: 0.56,
                        ),
                    itemBuilder: (context, i) {
                      final g = games[i];
                      return GestureDetector(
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
              ],
            ),
          const TopScrim(),
          Positioned(
            top: media.padding.top + AppSpacing.sm,
            left: AppSpacing.page,
            right: AppSpacing.page,
            child: Row(
              children: [
                GlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: l.back,
                  onTap: () => Navigator.maybePop(context),
                ),
                const Spacer(),
                if (boveda != null)
                  GlassIconButton(
                    icon: Icons.more_vert_rounded,
                    tooltip: l.moreOptions,
                    onTap: () => _options(context, ref, boveda),
                  ),
              ],
            ),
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
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
    if (picked == 0) {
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
        action: l.undo,
        onAction: () => actions.restore(boveda),
      );
    }
  }
}
