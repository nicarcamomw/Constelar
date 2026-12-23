import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../state/search_providers.dart';
import '../../state/worlds_providers.dart' show gameSagaProvider;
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

/// "Saga": the other worlds of its series, oldest first, this one ringed
/// among them and the kept ones with their status. Nothing when it's alone.
class SagaCard extends ConsumerWidget {
  const SagaCard({super.key, required this.igdbId});
  final int igdbId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(gameSagaProvider(igdbId));
    final saga = async.value;
    // Its shape while IGDB answers; folding away if there's none.
    final Widget child;
    if (saga == null && async.isLoading) {
      child = const _RowSkeleton();
    } else if (saga == null || saga.games.isEmpty) {
      child = const SizedBox(width: double.infinity);
    } else {
      child = _card(context, saga);
    }
    return AnimatedSize(
      duration: AppMotion.slow,
      curve: AppMotion.move,
      alignment: Alignment.topCenter,
      child: child,
    );
  }

  Widget _card(BuildContext context, GameSaga saga) {
    final here = saga.games.indexWhere((g) => g.id == igdbId);
    return AfterArrival(
      placeholder: const _RowSkeleton(),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: _CoverRowCard(
          icon: Icons.auto_stories_rounded,
          color: AppColors.astral,
          title: context.l.sagaTitle(saga.name),
          count: saga.games.length,
          startAt: math.max(0, here),
          tiles: [
            for (final g in saga.games)
              _CoverTile(
                result: g,
                tagColor: AppColors.lunaDim,
                statusTag: true,
                here: g.id == igdbId,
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
    this.startAt = 0,
  });

  final IconData icon;
  final Color color;
  final String title;
  final List<Widget> tiles;
  final int? count;
  final Widget? trailing;

  /// The tile it opens on, a little in from the left (as far as it goes).
  final int startAt;

  Widget _row(ScrollController? controller) => ListView.separated(
    controller: controller,
    scrollDirection: Axis.horizontal,
    // The next screenful built ahead: its covers are on their way before
    // the row is swiped to them, sharp as they come into sight.
    scrollCacheExtent: const ScrollCacheExtent.viewport(1),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    itemCount: tiles.length,
    separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
    itemBuilder: (_, i) => tiles[i],
  );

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
            // Two lines of its name and one of what it is, at any text size.
            height:
                _kTileWidth / kCoverAspect +
                math.max(
                  62,
                  AppSpacing.xs +
                      MediaQuery.textScalerOf(context)
                              .scale(AppFontSize.caption) *
                          (1.25 * 2 + 1.5),
                ),
            child: startAt == 0
                ? _row(null)
                : _OpensAt(index: startAt, count: tiles.length, builder: _row),
          ),
        ],
      ),
    );
  }
}

/// A row of tiles that opens on tile [index], a little in from the left
/// (as far as the row goes): its controller made once, at its first width.
class _OpensAt extends StatefulWidget {
  const _OpensAt({
    required this.index,
    required this.count,
    required this.builder,
  });
  final int index;
  final int count;
  final Widget Function(ScrollController controller) builder;

  @override
  State<_OpensAt> createState() => _OpensAtState();
}

class _OpensAtState extends State<_OpensAt> {
  ScrollController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _controller ??= () {
        const step = _kTileWidth + AppSpacing.md;
        final whole = widget.count * step - AppSpacing.md + AppSpacing.lg * 2;
        final most = math.max(0.0, whole - box.maxWidth);
        return ScrollController(
          initialScrollOffset: (widget.index * step - _kTileWidth * 0.6).clamp(
            0.0,
            most,
          ),
        );
      }();
      return widget.builder(_controller!);
    },
  );
}

/// One cover; tapping it opens the game's sheet, to add it or see it in
/// the library. A check marks the ones already there.
///
/// [statusTag]: the ones kept say their status instead of [tag]. [here]:
/// the world whose page this is, ringed, and not opened again.
class _CoverTile extends ConsumerWidget {
  const _CoverTile({
    required this.result,
    this.tag,
    required this.tagColor,
    this.statusTag = false,
    this.here = false,
  });
  final GameResult result;
  final String? tag;
  final Color tagColor;
  final bool statusTag;
  final bool here;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watch(libraryByIgdbProvider)[result.id];
    final mine = statusTag && owned != null;
    final shownTag = here
        ? l.sagaHere
        : mine
        ? l.status(owned.status)
        : tag;
    final color = here
        ? AppColors.astral
        : mine
        ? owned.status.color
        : tagColor;
    final meta = [
      ?shownTag,
      if (result.year != null) '${result.year}',
    ].join(' · ');
    final cover = ResultCover(result: result, width: _kTileWidth);
    return Semantics(
      button: !here,
      label: [result.name, meta].where((s) => s.isNotEmpty).join(', '),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: here ? null : () => showResultSheet(context, result),
        child: SizedBox(
          width: _kTileWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  if (here)
                    DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_kTileWidth * 0.1),
                        border: Border.all(color: AppColors.astral, width: 2),
                      ),
                      child: cover,
                    )
                  else
                    cover,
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
                  style: AppFonts.ui(size: AppFontSize.caption, color: color),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
