import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/glass/glass.dart';
import '../search/result_sheet.dart';
import '../search/search_screen.dart' show ResultCover;
import '../../../l10n/l10n.dart';
import '../../widgets/arrive.dart';
import '../../widgets/pressable.dart';

const double _kTileWidth = 104;

/// "DLC y complementos": the game's DLCs, expansions, remakes and
/// remasters from IGDB, as a row of covers. Nothing when it has none.
class ExtrasCard extends ConsumerWidget {
  const ExtrasCard({super.key, required this.igdbId});
  final int igdbId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(gameDetailsProvider(igdbId));
    final extras = async.value?.extras;
    if (async.value == null && async.isLoading) return const _RowSkeleton();
    if (extras == null || extras.isEmpty) return const SizedBox.shrink();
    final l = context.l;
    // Landing with IGDB's answer: a frame of its own, after the rest of it.
    return AfterArrival(
      placeholder: const _RowSkeleton(),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: _CoverRowCard(
          icon: Icons.extension_rounded,
          color: AppColors.astral,
          title: l.extrasTitle,
          count: extras.length,
          tiles: [
            for (final e in extras)
              _CoverTile(
                result: e.game,
                tag: _kindName(l, e.kind),
                tagColor: _kindColor(e.kind),
              ),
          ],
        ),
      ),
    );
  }
}

String _kindName(AppLocalizations l, ExtraKind kind) => switch (kind) {
  ExtraKind.dlc => l.extraDlc,
  ExtraKind.expansion => l.extraExpansion,
  ExtraKind.standalone => l.extraStandalone,
  ExtraKind.remake => l.extraRemake,
  ExtraKind.remaster => l.extraRemaster,
};

Color _kindColor(ExtraKind kind) => switch (kind) {
  ExtraKind.dlc => AppColors.seron,
  ExtraKind.expansion || ExtraKind.standalone => AppColors.completo,
  ExtraKind.remake || ExtraKind.remaster => AppColors.astral,
};

/// "Juegos similares", the last section: IGDB's similar games as covers,
/// and "Explorar" to dive into the Madriguera.
class SimilarCard extends ConsumerWidget {
  const SimilarCard({super.key, required this.game});
  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final id = game.igdbId;
    final async = id == null ? null : ref.watch(similarGamesProvider(id));
    final similar = async?.value;
    if (similar == null && async?.isLoading == true) {
      return const _RowSkeleton();
    }
    void explore() => context.push('/madriguera', extra: game);
    final explorer = TextButton.icon(
      onPressed: explore,
      icon: const Icon(Icons.hub_rounded, size: 18),
      label: Text(l.similarExplore),
      style: TextButton.styleFrom(foregroundColor: AppColors.astral),
    );
    // Without IGDB (added by hand) or no similar games: just the way in.
    if (similar == null || similar.isEmpty) {
      return GlassCard(
        onTap: explore,
        child: Row(
          children: [
            const Icon(Icons.hub_rounded, color: AppColors.astral),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                l.similarGames,
                style: AppFonts.ui(
                  size: AppFontSize.title,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.lunaFaint),
          ],
        ),
      );
    }
    return AfterArrival(
      placeholder: const GlassCard(
        child: CoverRowSkeleton(tileWidth: _kTileWidth, aspect: kCoverAspect),
      ),
      child: _CoverRowCard(
        icon: Icons.hub_rounded,
        color: AppColors.astral,
        title: l.similarGames,
        trailing: explorer,
        tiles: [
          for (final r in similar)
            _CoverTile(
              result: r,
              tag: r.genres.firstOrNull,
              tagColor: AppColors.lunaDim,
            ),
        ],
      ),
    );
  }
}

/// On Inicio: worlds like the best rated star ("Porque te gustó…"), the
/// ones not kept yet, with "Explorar" into its Madriguera. Nothing until
/// IGDB answers, nor when it has nothing new.
class LikedSimilarCard extends ConsumerWidget {
  const LikedSimilarCard({
    super.key,
    required this.igdbId,
    required this.title,
  });
  final int igdbId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final similar = ref.watch(similarGamesProvider(igdbId)).value;
    if (similar == null) return const SizedBox.shrink();
    final kept = ref.watch(libraryByIgdbProvider);
    final fresh = [
      for (final r in similar)
        if (r.id != igdbId && !kept.containsKey(r.id)) r,
    ];
    if (fresh.length < 3) return const SizedBox.shrink();
    return AfterArrival(
      placeholder: const _RowSkeleton(),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: _CoverRowCard(
          icon: Icons.favorite_rounded,
          color: AppColors.astral,
          title: l.exploreBecause(title),
          trailing: IconButton(
            tooltip: l.similarExplore,
            onPressed: () => context.push(
              '/madriguera',
              extra: GameResult(id: igdbId, name: title),
            ),
            icon: const Icon(Icons.hub_rounded, size: 18),
            color: AppColors.astral,
            visualDensity: VisualDensity.compact,
          ),
          tiles: [
            for (final r in fresh)
              _CoverTile(
                result: r,
                tag: r.genres.firstOrNull,
                tagColor: AppColors.lunaDim,
              ),
          ],
        ),
      ),
    );
  }
}

/// A row of covers on its way, in the card it will fill.
class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(bottom: AppSpacing.md),
    child: GlassCard(
      child: CoverRowSkeleton(tileWidth: _kTileWidth, aspect: kCoverAspect),
    ),
  );
}

class _CoverRowCard extends StatelessWidget {
  const _CoverRowCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.tiles,
    this.count,
    this.trailing,
  });

  final IconData icon;
  final Color color;
  final String title;
  final List<Widget> tiles;
  final int? count;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SizedBox(
              height: 32,
              child: Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.label(),
                    ),
                  ),
                  if (count != null)
                    Text(
                      '$count',
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaFaint,
                      ),
                    ),
                  ?trailing,
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: _kTileWidth / kCoverAspect + 62,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: tiles.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, i) => tiles[i],
            ),
          ),
        ],
      ),
    );
  }
}

/// One cover; tapping it opens the game's sheet, to add it or see it in
/// the library. A check marks the ones already there.
class _CoverTile extends ConsumerWidget {
  const _CoverTile({required this.result, this.tag, required this.tagColor});
  final GameResult result;
  final String? tag;
  final Color tagColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(libraryByIgdbProvider)[result.id];
    final meta = [?tag, if (result.year != null) '${result.year}'].join(' · ');
    return Semantics(
      button: true,
      label: [result.name, meta].where((s) => s.isNotEmpty).join(', '),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: () => showResultSheet(context, result),
        child: SizedBox(
          width: _kTileWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ResultCover(result: result, width: _kTileWidth),
                  if (owned != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: owned.status.color,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: AppColors.vacio,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                result.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  weight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              if (meta.isNotEmpty)
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: tagColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
