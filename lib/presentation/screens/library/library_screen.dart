import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/arrive.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/library_query.dart';
import '../../navigation/app_shell.dart';
import '../../state/library_providers.dart';
import '../../state/library_view_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/pressable.dart';
import 'status_sheet.dart';
import '../../../l10n/l10n.dart';
import '../../state/estrenos_providers.dart' show releaseCacheProvider;
import '../../widgets/estrenos/estrenos_section.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _arrival = ArrivalWindow();
  // Made in initState, not lazily: a lazy one could first be touched in
  // dispose (the screen left before its search was used), when ref is gone.
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: ref.read(libraryQueryProvider).search,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final games = ref.watch(visibleGamesProvider);
    final stats = ref.watch(libraryStatsProvider);
    final query = ref.watch(libraryQueryProvider);
    final grid = ref.watch(libraryGridProvider);
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final empty = games != null && stats.total == 0;

    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                top + AppSpacing.lg,
                AppSpacing.page,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: _Header(stats: stats, sort: query.sort, grid: grid),
              ),
            ),
            if (!empty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: GlassTextField(
                    controller: _search,
                    hint: context.l.librarySearchHint,
                    icon: Icons.search_rounded,
                    textInputAction: TextInputAction.search,
                    onChanged: ref
                        .read(libraryQueryProvider.notifier)
                        .setSearch,
                    suffix: query.search.isEmpty
                        ? null
                        : IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .clearButtonTooltip,
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.lunaFaint,
                            ),
                            onPressed: () {
                              _search.clear();
                              ref
                                  .read(libraryQueryProvider.notifier)
                                  .setSearch('');
                            },
                          ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: EstrenosSection()),
              SliverToBoxAdapter(
                child: _StatusFilter(
                  stats: stats,
                  selected: query.status,
                  ownedOnly: query.ownedOnly,
                ),
              ),
            ],
            if (games == null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverList.separated(
                  itemCount: 6,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (_, _) => const RowSkeleton(),
                ),
              )
            else if (empty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyLibrary(),
              )
            else if (games.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _NoResults(),
              )
            else if (grid)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  navBarClearance(context) + 64,
                ),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final scale = MediaQuery.textScalerOf(context);
                    final tile =
                        (constraints.crossAxisExtent - 2 * AppSpacing.md) / 3;
                    // The cover at its own shape, then a line of title and
                    // one of what it is to the Controller.
                    final extent =
                        tile / kCoverAspect +
                        AppSpacing.sm +
                        scale.scale(AppFontSize.body) * 1.25 +
                        scale.scale(AppFontSize.caption) * 1.4 +
                        6;
                    return SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: AppSpacing.lg,
                        crossAxisSpacing: AppSpacing.md,
                        mainAxisExtent: extent,
                      ),
                      itemCount: games.length,
                      itemBuilder: (context, i) => Arrive(
                        key: ValueKey(games[i].id),
                        play: _arrival.open(),
                        delay: Duration(milliseconds: i.clamp(0, 12) * 30),
                        rise: 0.08,
                        child: GameGridTile(game: games[i], width: tile),
                      ),
                    );
                  },
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  navBarClearance(context) + 64,
                ),
                sliver: SliverList.separated(
                  itemCount: games.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, i) => Arrive(
                    key: ValueKey(games[i].id),
                    play: _arrival.open(),
                    delay: Duration(milliseconds: i.clamp(0, 10) * 40),
                    rise: 0.08,
                    child: GameTile(game: games[i]),
                  ),
                ),
              ),
          ],
        ),
        if (!empty)
          Positioned(
            right: AppSpacing.page,
            bottom: bottom + 96,
            child: SeronButton(
              label: context.l.add,
              icon: Icons.add_rounded,
              onPressed: () => context.go('/buscar'),
            ),
          ),
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.stats, required this.sort, required this.grid});

  final LibraryStats stats;
  final LibrarySort sort;
  final bool grid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l.navLibrary,
                style: AppFonts.display(size: AppFontSize.display),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                stats.total == 0
                    ? context.l.libraryNoWorldsYet
                    : '${context.l.worldsCount(stats.total)} · ${context.l.starsCount(stats.stars)} · ${formatHours(stats.totalHours)}',
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ],
          ),
        ),
        GlassIconButton(
          icon: Icons.inventory_2_outlined,
          tooltip: context.l.bovedasTitle,
          onTap: () => context.push('/bovedas'),
        ),
        if (stats.total > 0) ...[
          const SizedBox(width: AppSpacing.sm),
          // Covers or a list; it stays as it's left.
          GlassIconButton(
            icon: grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded,
            tooltip: grid
                ? context.l.libraryViewList
                : context.l.libraryViewGrid,
            onTap: () => setLibraryGrid(ref, !grid),
          ),
          const SizedBox(width: AppSpacing.sm),
          PopupMenuButton<LibrarySort>(
            tooltip: context.l.sortTooltip,
            initialValue: sort,
            color: AppColors.abismo,
            elevation: 8,
            position: PopupMenuPosition.under,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card - 4),
              side: const BorderSide(color: Color(0x33BFD6FF)),
            ),
            onSelected: ref.read(libraryQueryProvider.notifier).setSort,
            itemBuilder: (_) => [
              for (final s in LibrarySort.values)
                PopupMenuItem(
                  value: s,
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: s == sort ? AppColors.seron : Colors.transparent,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        context.l.sort(s),
                        style: AppFonts.ui(
                          size: AppFontSize.bodyLg,
                          color: s == sort ? AppColors.seron : AppColors.luna,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            child: IgnorePointer(
              child: GlassIconButton(
                icon: Icons.swap_vert_rounded,
                onTap: () {},
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StatusFilter extends ConsumerWidget {
  const _StatusFilter({
    required this.stats,
    required this.selected,
    required this.ownedOnly,
  });

  final LibraryStats stats;
  final GameStatus? selected;
  final bool ownedOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(libraryQueryProvider.notifier);
    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.md,
        ),
        children: [
          GlassChip(
            label: context.l.filterAll,
            count: stats.total,
            selected: selected == null,
            onTap: () => notifier.setStatus(null),
          ),
          for (final s in GameStatus.values) ...[
            const SizedBox(width: AppSpacing.sm),
            GlassChip(
              label: context.l.statusPlural(s),
              icon: s.icon,
              count: stats.count(s),
              color: s.color,
              selected: selected == s,
              onTap: () => notifier.setStatus(selected == s ? null : s),
            ),
          ],
          // Adds to the status chosen: "Pendientes I already have".
          if (stats.owned > 0 || ownedOnly) ...[
            const SizedBox(width: AppSpacing.sm),
            GlassChip(
              label: context.l.filterOwned,
              icon: Icons.shopping_bag_rounded,
              count: stats.owned,
              color: AppColors.comprado,
              selected: ownedOnly,
              onTap: () => notifier.setOwnedOnly(!ownedOnly),
            ),
          ],
        ],
      ),
    );
  }
}

/// One world in the list. Tap opens it; long-press changes its status.
class GameTile extends ConsumerWidget {
  const GameTile({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = [
      if (game.genres.isNotEmpty)
        game.genres.take(2).map(context.l.genre).join(', '),
      if (game.platform != null) context.l.platform(game.platform!),
    ].join(' · ');
    // A game still to come: the day it comes out.
    final release = game.status == GameStatus.pendiente
        ? ref.watch(releaseCacheProvider.select((c) => c.forGame(game)?.date))
        : null;
    final coming =
        release != null &&
        release.isAfter(DateUtils.dateOnly(ref.read(clockProvider)()));
    return GestureDetector(
      onLongPress: () => showStatusSheet(context, ref, game),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        tint: game.status == GameStatus.jugando ? AppColors.seron : null,
        glow: game.status == GameStatus.jugando ? 0.35 : 0,
        onTap: () => context.push('/juego/${game.id}'),
        child: Row(
          children: [
            GameCover(game: game, width: 54, heroTag: 'cover-${game.id}'),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.title,
                      weight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      StatusPill(game.status, compact: true),
                      const SizedBox(width: AppSpacing.sm),
                      if (coming)
                        Flexible(
                          child: Text(
                            context.l.estrenoComing(formatDay(release)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              color: AppColors.seron,
                            ),
                          ),
                        ),
                      if (game.owned) ...[
                        Icon(
                          Icons.shopping_bag_rounded,
                          size: 13,
                          color: AppColors.comprado.withValues(alpha: 0.85),
                          semanticLabel: context.l.ownedOn,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      if (game.hours > 0)
                        Text(
                          formatHours(game.hours),
                          style: AppFonts.ui(
                            size: AppFontSize.caption,
                            color: AppColors.lunaFaint,
                          ),
                        ),
                      const Spacer(),
                      if (game.rating != null)
                        RatingStars(rating: game.rating, size: 12),
                    ],
                  ),
                  if (game.status == GameStatus.jugando) ...[
                    const SizedBox(height: AppSpacing.sm),
                    GlowProgress(value: game.progress / 100, height: 3),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One world in the grid: its cover large, the status on it, and under it
/// the title with the hours or the stars. Tap opens it; long-press changes
/// its status.
class GameGridTile extends ConsumerWidget {
  const GameGridTile({super.key, required this.game, required this.width});

  final Game game;

  /// The cover's width: the grid's column.
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final status = game.status;
    final caption = game.rating != null
        ? null
        : game.hours > 0
        ? formatHours(game.hours)
        : l.status(status);
    return Semantics(
      button: true,
      label: [
        game.title,
        l.status(status),
        if (game.hours > 0) formatHours(game.hours),
        if (status == GameStatus.jugando) '${game.progress} %',
        if (game.rating != null) l.starsA11y(game.rating!),
        if (game.owned) l.ownedOn,
      ].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        onLongPress: () => showStatusSheet(context, ref, game),
        child: Pressable(
          radius: width * 0.1,
          onTap: () => context.push('/juego/${game.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  GameCover(
                    game: game,
                    width: width,
                    heroTag: 'cover-${game.id}',
                  ),
                  // Its status, as a small light in the corner.
                  Positioned(
                    top: 6,
                    left: 6,
                    child: _StatusDot(status: status),
                  ),
                  if (game.owned)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _CornerIcon(
                        icon: Icons.shopping_bag_rounded,
                        color: AppColors.comprado,
                      ),
                    ),
                  // How far along, across the foot of the cover.
                  if (status == GameStatus.jugando)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      child: GlowProgress(
                        value: game.progress / 100,
                        height: 3,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                game.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.ui(weight: FontWeight.w600, height: 1.25),
              ),
              if (caption != null)
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaFaint,
                    height: 1.4,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: RatingStars(rating: game.rating, size: 11),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A status's icon in a small disc of night glass, its color around it.
class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});
  final GameStatus status;

  @override
  Widget build(BuildContext context) =>
      _CornerIcon(icon: status.icon, color: status.color);
}

class _CornerIcon extends StatelessWidget {
  const _CornerIcon({required this.icon, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.vacio.withValues(alpha: 0.72),
      border: Border.all(color: color.withValues(alpha: 0.7)),
    ),
    child: Icon(icon, size: 13, color: color),
  );
}

class _EmptyLibrary extends ConsumerWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        navBarClearance(context),
      ),
      child: Center(
        child:
            GlassCard(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '書庫',
                        style: AppFonts.kanji(size: 44, color: AppColors.seron),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        context.l.libraryEmptyTitle,
                        textAlign: TextAlign.center,
                        style: AppFonts.display(size: AppFontSize.titleLg),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        context.l.libraryEmptyBody,
                        textAlign: TextAlign.center,
                        style: AppFonts.ui(
                          color: AppColors.lunaDim,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SeronButton(
                        label: context.l.addFirstGame,
                        icon: Icons.add_rounded,
                        onPressed: () => context.go('/buscar'),
                      ),
                    ],
                  ),
                )
                .animate()
                .fadeIn(duration: AppMotion.slow)
                .scaleXY(begin: 0.96, curve: AppMotion.enter),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: navBarClearance(context)),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.blur_on_rounded,
              size: 40,
              color: AppColors.lunaFaint,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.l.noWorldsHere,
              style: AppFonts.ui(
                size: AppFontSize.title,
                color: AppColors.lunaDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
