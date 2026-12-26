import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../state/worlds_providers.dart';
import '../../widgets/baked_backdrop.dart';
import '../../widgets/game/game_visuals.dart' show kCoverAspect;
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/net_image.dart';
import '../../widgets/sky/starfield.dart';
import '../../widgets/sliver_by_width.dart';
import '../search/search_screen.dart' show ResultTile;
import '../sunny/movies/movie_grid.dart' show posterColumns;

/// A studio's worlds: Team Cherry's, FromSoftware's. Its logo, its name
/// and the worlds it made, the newest first.
class StudioScreen extends ConsumerWidget {
  const StudioScreen({super.key, required this.id, this.name});

  final int id;

  /// Its name as the ficha said it: shown while the rest comes.
  final String? name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final async = ref.watch(gameStudioProvider(id));
    final studio = async.value;
    final games = studio?.games;
    final top = MediaQuery.paddingOf(context).top;
    // Behind it: its best known world's cover, blurred into the sky.
    final backdrop = games
        ?.where((g) => g.coverId != null)
        .firstOrNull
        ?.coverUrl();

    return Scaffold(
      backgroundColor: AppColors.vacio,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Starfield(seed: 23),
          if (backdrop != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 420,
              child: IgnorePointer(
                child: BakedBackdrop(
                  url: backdrop,
                  opacity: 0.4,
                  brightest: BakedBackdrop.forWordsOverSky,
                  blur: 40,
                  decodeWidth: 200,
                ),
              ),
            ),
          CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  top + 64,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                sliver: SliverToBoxAdapter(
                  child: _Header(
                    name: studio?.name ?? name,
                    logo: studio?.logoUrl(),
                    count: games?.length,
                    loading: studio == null && async.isLoading,
                  ),
                ),
              ),
              if (games != null && games.isNotEmpty) ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SectionLabel(l.studioWorks),
                  ),
                ),
                _Grid(games: games),
              ] else if (async.hasError && !async.isLoading)
                SliverToBoxAdapter(
                  child: _Notice(
                    text: l.searchUnreachable,
                    onRetry: () => ref.invalidate(gameStudioProvider(id)),
                  ),
                )
              else if (async.hasValue)
                SliverToBoxAdapter(child: _Notice(text: l.studioNoWorlds))
              else ...[
                // Its shape while IGDB answers: the label, then the covers.
                const SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
                  sliver: SliverToBoxAdapter(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: LoadingBlock(width: 96, height: 12),
                    ),
                  ),
                ),
                const _Grid(games: null),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
          const TopScrim(),
          Positioned(
            top: top + AppSpacing.sm,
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

class _Header extends StatelessWidget {
  const _Header({this.name, this.logo, this.count, this.loading = false});
  final String? name;
  final String? logo;
  final int? count;

  /// Waiting for IGDB: its logo and its count are shapes.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final n = name;
    return Row(
      children: [
        // Its logo on a light tile: most are drawn for white pages.
        Container(
          width: 72,
          height: 72,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: logo == null
                ? AppColors.seron.withValues(alpha: 0.14)
                : const Color(0xFFE9EEF7),
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.seron.withValues(alpha: 0.35)),
          ),
          alignment: Alignment.center,
          child: loading
              ? const LoadingBlock(width: 56, height: 56, radius: 12)
              : logo != null
              ? NetImage(
                  url: logo!,
                  width: 56,
                  height: 56,
                  decodeWidth: 168,
                  fit: BoxFit.contain,
                )
              : Text(
                  n == null || n.isEmpty ? '' : n.characters.first,
                  style: AppFonts.display(
                    size: AppFontSize.headline,
                    color: AppColors.seron,
                  ),
                ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (n == null)
                const LoadingBlock(width: 180, height: 26)
              else
                Text(n, style: AppFonts.display(size: AppFontSize.headline)),
              const SizedBox(height: AppSpacing.xs),
              if (loading)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: LoadingBlock(width: 120, height: 14),
                )
              else
                Text(
                  count == null
                      ? l.studioLabel
                      : '${l.studioLabel} · ${l.worldsCount(count!)}',
                  style: AppFonts.ui(color: AppColors.seron),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Its worlds, as Buscar shows them; their shapes while they come.
class _Grid extends StatelessWidget {
  const _Grid({required this.games});
  final List<GameResult>? games;

  @override
  Widget build(BuildContext context) {
    final list = games;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        0,
      ),
      sliver: SliverByWidth(
        builder: (context, w) {
          final cols = posterColumns(w);
          final scale = MediaQuery.textScalerOf(context);
          final tile = (w - (cols - 1) * AppSpacing.md) / cols;
          final extent =
              tile / kCoverAspect +
              AppSpacing.sm +
              scale.scale(AppFontSize.caption) * 1.5 +
              4;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: AppSpacing.lg,
              crossAxisSpacing: AppSpacing.md,
              mainAxisExtent: extent,
            ),
            itemCount: list?.length ?? cols * 3,
            itemBuilder: (context, i) => list == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LoadingBlock(
                        height: tile / kCoverAspect,
                        radius: tile * 0.1,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      // Its year and consoles, coming.
                      LoadingBlock(width: tile * 0.6, height: 10),
                    ],
                  )
                : ResultTile(result: list[i]),
          );
        },
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.onRetry});
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaDim),
        ),
        if (onRetry != null)
          TextButton(
            onPressed: onRetry,
            child: Text(
              context.l.retry,
              style: AppFonts.ui(
                color: AppColors.seron,
                weight: FontWeight.w600,
              ),
            ),
          ),
      ],
    ),
  );
}
