import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/boveda.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/usurpadores/usurpador_catalog.dart';
import '../../../l10n/l10n.dart';
import '../../state/boveda_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/arrive.dart';
import '../../widgets/boveda/boveda_pieces.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/gone_page.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sliver_by_width.dart';
import '../../widgets/usurpador/usurpador_visuals.dart';
import 'bovedas_screen.dart' show BovedasEmpty;

/// A public world as what a shelf shows: a cover is drawn from a [Game] or
/// a [Movie], so it gets one.
BovedaItem _asItem(PublicBoveda b, PublicWorld w, int i) =>
    switch (b.ambiente) {
      Ambiente.tsuki => BovedaItem.game(
        Game(
          id: 'public-$i',
          title: w.title,
          status: GameStatus.pendiente,
          coverUrl: w.coverUrl,
          igdbId: w.igdbId,
          addedAt: DateTime(2000),
          updatedAt: DateTime(2000),
        ),
      ),
      Ambiente.sunny => BovedaItem.poster(w.title, w.coverUrl),
    };

/// Where a public world's ficha is, kept here or not; null for one its
/// owner added by hand. Sunny's have the same id either way.
String? _ficha(WidgetRef ref, PublicBoveda b, PublicWorld w) {
  switch (b.ambiente) {
    case Ambiente.sunny:
      final id = w.tmdbId;
      if (id == null) return null;
      final title = Movie.idFor(id, series: w.isSeries);
      return '/pelicula/${Uri.encodeComponent(title)}';
    case Ambiente.tsuki:
      final id = w.igdbId;
      if (id == null) return null;
      final owned = ref.watch(libraryByIgdbProvider)[id];
      return owned != null ? '/juego/${owned.id}' : '/juego/igdb/$id';
  }
}

/// Everyone's open Bóvedas, those of the world around.
class PublicBovedasScreen extends ConsumerWidget {
  const PublicBovedasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final palette = AmbientPalette.of(context);
    final list = ref
        .watch(publicBovedasProvider)
        .whenData(
          (all) => [
            for (final b in all)
              if (b.ambiente == palette.ambiente) b,
          ],
        );
    return _Page(
      seed: 71,
      title: l.bovedasPublicTitle,
      child: RefreshIndicator(
        color: palette.accent,
        backgroundColor: palette.deep,
        onRefresh: () async {
          try {
            ref.invalidate(publicBovedasProvider);
            await ref.read(publicBovedasProvider.future);
          } on Object {
            // Said on the page itself.
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                MediaQuery.paddingOf(context).top + 76,
                AppSpacing.page,
                AppSpacing.xl,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(
                  l.bovedasPublicIntro,
                  style: AppFonts.ui(color: AppColors.lunaDim, height: 1.5),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
              ),
              // Each made as it comes near: there may be a hundred, with
              // four covers each.
              sliver: list.when(
                loading: () => SliverList.builder(
                  itemCount: 4,
                  itemBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: RowSkeleton(),
                  ),
                ),
                error: (_, _) => SliverToBoxAdapter(
                  child: GlassCard(
                    onTap: () => ref.invalidate(publicBovedasProvider),
                    child: Text(
                      l.bovedasPublicError,
                      style: AppFonts.ui(color: AppColors.lunaDim),
                    ),
                  ),
                ),
                data: (items) => items.isEmpty
                    ? SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xl,
                          ),
                          child: Column(
                            children: [
                              BovedasEmpty(
                                icon: Icons.public_off_rounded,
                                text: l.bovedasPublicEmpty,
                                hint: l.bovedasPublicFirst,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              BovedaButton(
                                ambiente: palette.ambiente,
                                label: l.bovedasOpen,
                                icon: Icons.inventory_2_outlined,
                                onPressed: () => context.canPop()
                                    ? context.pop()
                                    : context.go('/bovedas'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverList.builder(
                        itemCount: items.length,
                        itemBuilder: (_, i) => Padding(
                          key: ValueKey(items[i].id),
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Settling(
                            index: i,
                            child: _PublicTile(boveda: items[i]),
                          ),
                        ),
                      ),
              ),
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
    final covers = boveda.faces.take(4).toList();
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
                bovedaCount(l, boveda.ambiente, boveda.count),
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
          if (boveda.note case final note?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(color: AppColors.lunaDim, height: 1.35),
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
                      builder: (context, c) => BovedaCover(
                        item: _asItem(boveda, w, i),
                        width: c.maxWidth,
                      ),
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
          ? (all.isLoading
                ? const SizedBox.expand()
                : all.hasError
                // Not known: the list didn't come.
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      child: GlassCard(
                        onTap: () => ref.invalidate(publicBovedasProvider),
                        child: Text(
                          l.bovedasPublicError,
                          textAlign: TextAlign.center,
                          style: AppFonts.ui(color: AppColors.lunaDim),
                        ),
                      ),
                    ),
                  )
                // Closed, or let go by its owner, since the list was read.
                : const GoneNote())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: BovedaHeader(
                    face: b.worlds.isEmpty
                        ? null
                        : _asItem(b, b.faces.first, 0),
                    label: l.bovedasPublicTitle,
                    name: b.name,
                    note: b.note,
                    accent: AmbientPalette.forAmbiente(b.ambiente).accent,
                    below: [
                      Row(
                        children: [
                          OwnerAvatar(boveda: b, size: 32),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              '${l.bovedaBy(b.ownerName ?? l.someController)} · ${bovedaCount(l, b.ambiente, b.count)}',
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
                      gridDelegate: bovedaGrid(
                        context,
                        width,
                        aspect: bovedaAspect(b.ambiente),
                      ),
                      itemBuilder: (context, i) {
                        final w = b.worlds[i];
                        final route = _ficha(ref, b, w);
                        return Settling(
                          index: i,
                          child: BovedaCell(
                            item: _asItem(b, w, i),
                            onTap: route == null
                                ? null
                                // Its page at once, its ficha coming in:
                                // without internet it says so there.
                                : () => context.push(route),
                          ),
                        );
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
      backgroundColor: AmbientPalette.of(context).background,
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
