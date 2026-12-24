import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/boveda.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sliver_by_width.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import 'boveda_screen.dart' show bovedaGrid;
import '../../widgets/pressable.dart';
import 'bovedas_screen.dart' show BovedasEmpty;

/// A public world as a cover: GameCover draws a [Game], so it gets one.
Game _asGame(PublicWorld w, int i) => Game(
  id: 'public-$i',
  title: w.title,
  status: GameStatus.pendiente,
  coverUrl: w.coverUrl,
  igdbId: w.igdbId,
  addedAt: DateTime(2000),
  updatedAt: DateTime(2000),
);

/// Everyone's open Bóvedas.
class PublicBovedasScreen extends ConsumerWidget {
  const PublicBovedasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final list = ref.watch(publicBovedasProvider);
    return _Page(
      seed: 71,
      title: l.bovedasPublicTitle,
      child: RefreshIndicator(
        color: AppColors.seron,
        backgroundColor: AppColors.abismo,
        onRefresh: () async {
          try {
            ref.invalidate(publicBovedasProvider);
            await ref.read(publicBovedasProvider.future);
          } on Object {
            // Said on the page itself.
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            MediaQuery.paddingOf(context).top + 76,
            AppSpacing.page,
            MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
          ),
          children: [
            Text(
              l.bovedasPublicIntro,
              style: AppFonts.ui(color: AppColors.lunaDim, height: 1.5),
            ),
            const SizedBox(height: AppSpacing.xl),
            ...list.when(
              loading: () => [
                for (var i = 0; i < 4; i++)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: RowSkeleton(),
                  ),
              ],
              error: (_, _) => [
                GlassCard(
                  onTap: () => ref.invalidate(publicBovedasProvider),
                  child: Text(
                    l.bovedasPublicError,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                ),
              ],
              data: (items) => items.isEmpty
                  ? [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xl,
                        ),
                        child: BovedasEmpty(
                          icon: Icons.public_off_rounded,
                          text: l.bovedasPublicEmpty,
                        ),
                      ),
                    ]
                  : [
                      for (final (i, b) in items.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: _PublicTile(boveda: b)
                              .animate(delay: (40 * i).ms)
                              .fadeIn(duration: AppMotion.slow),
                        ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The owner's face (their avatar Usurpador) or a quiet initial.
class OwnerAvatar extends StatelessWidget {
  const OwnerAvatar({super.key, required this.boveda, this.size = 28});
  final PublicBoveda boveda;
  final double size;

  @override
  Widget build(BuildContext context) {
    final u = boveda.ownerAvatar == null
        ? null
        : UsurpadorCatalog.byId(boveda.ownerAvatar!);
    if (u != null) return UsurpadorAvatar(usurpador: u, size: size);
    final name = boveda.ownerName ?? '';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.astral.withValues(alpha: 0.18),
        border: Border.all(color: AppColors.astral.withValues(alpha: 0.5)),
      ),
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: AppFonts.ui(size: size * 0.45, weight: FontWeight.w600),
      ),
    );
  }
}

class _PublicTile extends StatelessWidget {
  const _PublicTile({required this.boveda});
  final PublicBoveda boveda;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final covers = boveda.worlds.take(4).toList();
    return GlassCard(
      onTap: () => context.push('/bovedas/publicas/${boveda.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OwnerAvatar(boveda: boveda),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l.bovedaBy(boveda.ownerName ?? l.someController),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ),
              Text(
                l.bovedaWorlds(boveda.count),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            boveda.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(
              size: AppFontSize.title,
              weight: FontWeight.w600,
            ),
          ),
          if (covers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                for (final (i, w) in covers.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) =>
                          GameCover(game: _asGame(w, i), width: c.maxWidth),
                    ),
                  ),
                ],
                for (var i = covers.length; i < 4; i++) ...[
                  const SizedBox(width: AppSpacing.sm),
                  const Expanded(child: SizedBox()),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One public Bóveda, open: its worlds, to look at (and bring home).
class PublicBovedaScreen extends ConsumerWidget {
  const PublicBovedaScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final all = ref.watch(publicBovedasProvider);
    final b = all.value?.where((x) => x.id == id).firstOrNull;
    return _Page(
      seed: 73,
      title: b?.name ?? '',
      named: true,
      child: b == null
          // Closed, or let go by its owner, since the list was read.
          ? (all.isLoading ? const SizedBox.expand() : const GoneNote())
          : CustomScrollView(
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
                        l.bovedasPublicTitle.toUpperCase(),
                        style: AppFonts.label(color: AppColors.seron),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        b.name,
                        style: AppFonts.display(size: AppFontSize.display),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          OwnerAvatar(boveda: b, size: 32),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              '${l.bovedaBy(b.ownerName ?? l.someController)} · ${l.bovedaWorlds(b.count)}',
                              style: AppFonts.ui(color: AppColors.lunaDim),
                            ),
                          ),
                        ],
                      ),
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
                      itemCount: b.worlds.length,
                      gridDelegate: bovedaGrid(context, width),
                      itemBuilder: (context, i) {
                        final w = b.worlds[i];
                        return Pressable(
                          radius: AppRadius.chip,
                          onTap: w.igdbId == null
                              ? null
                              : () {
                                  // Its page at once, its ficha coming in:
                                  // without internet it says so there.
                                  final owned = ref.read(
                                    libraryByIgdbProvider,
                                  )[w.igdbId];
                                  context.push(
                                    owned != null
                                        ? '/juego/${owned.id}'
                                        : '/juego/igdb/${w.igdbId}',
                                  );
                                },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LayoutBuilder(
                                builder: (context, c) => GameCover(
                                  game: _asGame(w, i),
                                  width: c.maxWidth,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                w.title,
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
    );
  }
}

/// The sky, the content, and a way back.
class _Page extends StatelessWidget {
  const _Page({
    required this.seed,
    required this.title,
    required this.child,
    this.named = false,
  });
  final int seed;
  final String title;

  /// Its content opens with the title written large.
  final bool named;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Starfield(seed: seed),
          child,
          const TopScrim(firm: true),
          ScreenTopBar(title: title, onceScrolled: named),
        ],
      ),
    );
  }
}
