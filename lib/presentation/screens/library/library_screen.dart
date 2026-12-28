import '../../state/worlds_providers.dart'
    show libraryTimesProvider, sortTimesProvider;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/sliver_fade.dart';
import '../../widgets/arrive.dart';
import '../../widgets/sliver_by_width.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/catalog/catalog.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/library_query.dart';
import '../../../domain/logic/tonight.dart';
import '../../navigation/app_shell.dart';
import '../../state/ambiente_providers.dart';
import '../../state/library_providers.dart';
import '../../state/live_watch.dart';
import '../../state/library_view_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/game/genre_icons.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/glass/glass.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../state/search_providers.dart' show searchTextProvider;
import '../../widgets/nothing_here.dart';
import '../../widgets/library/shelves.dart';
import '../../widgets/library/priority_sheet.dart';
import '../../widgets/library/spine_shelf.dart';
import '../../widgets/library/status_groups.dart';
import '../../widgets/library/status_arc.dart';
import '../../widgets/library/tonight_card.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/pressable.dart';
import '../../widgets/search/refine.dart';
import 'status_sheet.dart';
import '../../../l10n/l10n.dart';
import '../../state/estrenos_providers.dart'
    show notOutYetProvider, releaseCacheProvider;
import '../../widgets/estrenos/estrenos_section.dart';
import '../sunny/movies/movie_grid.dart' show posterColumns;
import '../../widgets/rating_icons.dart';

/// The shelves, in the order they're read: what's under way and what waits
/// first, then the stars, then the dark.
const _shelfOrder = [
  GameStatus.jugando,
  GameStatus.pendiente,
  GameStatus.terminado,
  GameStatus.completo,
  GameStatus.abandonado,
];

void _openGame(BuildContext context, Game g) => context.push('/juego/${g.id}');

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _arrival = ArrivalWindow();
  final _anchors = ShelfAnchors();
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
    _anchors.dispose();
    super.dispose();
  }

  /// [games] all together, the way [layout] lays them out.
  Widget _together(
    List<Game> games,
    LibraryLayout layout, {
    required bool showStatus,
    required double bottom,
  }) => switch (layout) {
    LibraryLayout.covers => _gameGrid(
      context,
      games,
      _arrival,
      showStatus: showStatus,
      bottom: bottom,
    ),
    LibraryLayout.spines => _gameSpines(
      context,
      ref,
      games,
      _arrival,
      bottom: bottom,
    ),
    LibraryLayout.list => SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        bottom,
      ),
      sliver: SliverList.separated(
        itemCount: games.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, i) => Arrive(
          key: ValueKey(games[i].id),
          // Over the view it replaces: no empty moment between them.
          from: 0.3,
          play: _arrival.open(),
          delay: Duration(milliseconds: i.clamp(0, 10) * 40),
          rise: 0.08,
          child: GameTile(game: games[i]),
        ),
      ),
    ),
  };

  /// The shelves as last made, each with the worlds it was made for: a
  /// world changed (here, or while the tab was out of sight) makes again
  /// only the shelves it was on or goes to, not every one.
  final _shelves = <GameStatus, (List<Game>, Widget)>{};
  (List<Game>, Widget)? _tonightMade;

  Widget _shelf(GameStatus st, List<Game> games) {
    final made = _shelves[st];
    if (made != null && listEquals(made.$1, games)) return made.$2;
    final shelf = _GameShelf(
      key: ValueKey(st),
      status: st,
      games: games,
      anchors: _anchors,
    );
    _shelves[st] = (games, shelf);
    return shelf;
  }

  Widget _tonight(List<Game> games) {
    final made = _tonightMade;
    if (made != null && listEquals(made.$1, games)) return made.$2;
    final tonight = _Tonight(games: games);
    _tonightMade = (games, tonight);
    return tonight;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // What they read of the context (the language, the text size) changed.
    _shelves.clear();
    _tonightMade = null;
  }

  @override
  Widget build(BuildContext context) {
    // Searched from elsewhere (a genre in the sky): the field says so too.
    ref.listen(libraryQueryProvider.select((q) => q.search), (_, search) {
      if (search != _search.text) _search.text = search;
    });
    final all = ref.watchLive(gamesProvider).value;
    final stats = ref.watchLive(libraryStatsProvider);
    final query = ref.watchLive(libraryQueryProvider);
    final layout = ref.watchLive(libraryLayoutProvider);
    final shelves = ref.watchLive(tsukiShelvesProvider);
    final folded = ref.watchLive(tsukiFoldedProvider);
    final top = MediaQuery.paddingOf(context).top;
    final empty = all != null && stats.total == 0;
    final searching = query.search.trim().isNotEmpty;
    // All together, every status: each in its own part, if so chosen.
    final grouped =
        (searching || !shelves) &&
        query.status == null &&
        ref.watchLive(tsukiGroupedProvider);
    // By shelves every status at once (each in its own); all together, the
    // status its pills pick.
    final playing = ref.watchLive(tsukiPlayingOrderProvider);
    final shown = all == null
        ? null
        : libraryOrder(
            shelves ? query.copyWith(status: null) : query,
            all,
            playing,
            times: ref.watchLive(sortTimesProvider),
          );
    final l = context.l;

    return Stack(
      children: [
        // By status, its titles stay at the top: under the status bar, not
        // behind it.
        Padding(
          padding: EdgeInsets.only(top: grouped ? top : 0),
          child: CustomScrollView(
            // Its own place kept: back from the other ambiente, it's where it
            // was left.
            key: const PageStorageKey('tsuki:biblioteca'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  (grouped ? 0 : top) + AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: _Header(stats: stats, shelves: shelves),
                ),
              ),
              if (!empty) ...[
                SliverToBoxAdapter(
                  child: _Filters(
                    statuses: !shelves,
                    stats: stats,
                    query: query,
                    field: GlassTextField(
                      controller: _search,
                      hint: l.librarySearchHint,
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
              ],
              if (shown == null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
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
              else if (shown.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _NoResults(
                    filtered:
                        query.narrowing > 0 ||
                        (!shelves && query.status != null),
                    search: query.search.trim(),
                  ),
                )
              // All together, by status: a part for each, folding away.
              else if (grouped) ...[
                for (final st in _shelfOrder)
                  if (shown.where((g) => g.status == st).toList()
                      case final list when list.isNotEmpty)
                    StatusGroup(
                      key: ValueKey(st),
                      title: l.statusPlural(st),
                      count: list.length,
                      icon: st.icon,
                      color: st.color,
                      folded: folded.contains(st.name),
                      onToggle: () => ref
                          .read(tsukiFoldedProvider.notifier)
                          .toggle(st.name),
                      pinnedColor: AppColors.vacio.withValues(alpha: 0.94),
                      action: st == GameStatus.jugando && list.length > 1
                          ? PriorityButton(
                              onTap: () => _prioritize(context, ref),
                            )
                          : null,
                      body: () => _together(
                        list,
                        layout,
                        showStatus: false,
                        bottom: AppSpacing.md,
                      ),
                    ),
                SliverToBoxAdapter(
                  child: SizedBox(height: navBarClearance(context)),
                ),
              ]
              // All together, or words in the field: covers or a list.
              // Words typed: the list arrives tile by tile (Arrive); cleared,
              // the shelves fade back in, never from empty.
              else if (searching || !shelves)
                _together(
                  shown,
                  layout,
                  showStatus: searching || query.status == null,
                  bottom: navBarClearance(context),
                )
              else
                SliverFadeIn(
                  key: const ValueKey(#shelves),
                  from: 0.3,
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(child: _tonight(shown)),
                      for (final st in _shelfOrder)
                        if (shown.where((g) => g.status == st).toList()
                            case final list when list.isNotEmpty)
                          SliverToBoxAdapter(child: _shelf(st, list)),
                      SliverToBoxAdapter(
                        child: SizedBox(height: navBarClearance(context)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.stats, required this.shelves});

  final LibraryStats stats;
  final bool shelves;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.navLibrary,
                style: AppFonts.display(size: AppFontSize.display),
              ),
            ),
            GlassIconButton(
              icon: Icons.inventory_2_outlined,
              tooltip: l.bovedasTitle,
              // A square, as the one beside it.
              size: ViewSquare.size,
              radius: ViewSquare.radius,
              onTap: () => context.push('/bovedas'),
            ),
            if (stats.total > 0) ...[
              const SizedBox(width: AppSpacing.sm),
              // By shelves or all together: how the library is laid out.
              ViewSquare(
                shelves: shelves,
                color: AppColors.seron,
                label: shelves ? l.movieViewShelves : l.movieViewGrid,
                onTap: () => setTsukiShelves(ref, !shelves),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: Text(
                stats.total == 0
                    ? l.libraryNoWorldsYet
                    // Each figure whole on its line ("594 h", never "594"
                    // with its "h" alone under it).
                    : [
                        l.worldsCount(stats.total),
                        l.starsCount(stats.stars),
                        formatHours(stats.totalHours),
                      ].map((p) => p.replaceAll(' ', '\u00A0')).join(' · '),
                style: AppFonts.ui(color: AppColors.lunaDim),
              ),
            ),
            // Up here, not floating over the shelves: it hid the names of
            // the covers under it. (Empty, the page has its own.)
            if (stats.total > 0) ...[
              const SizedBox(width: AppSpacing.sm),
              GlassChip(
                label: l.add,
                icon: Icons.add_rounded,
                color: AppColors.seron,
                selected: true,
                onTap: () => context.go('/buscar'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

IconData _sortIcon(LibrarySort s) => switch (s) {
  LibrarySort.recientes => Icons.history_rounded,
  LibrarySort.titulo => Icons.sort_by_alpha_rounded,
  LibrarySort.horas => Icons.schedule_rounded,
  LibrarySort.nota => Icons.star_rounded,
  LibrarySort.corto => Icons.hourglass_bottom_rounded,
};

/// The field with the filters in a square beside it, the filters that are
/// on to take off, and (all together) the statuses as pills.
class _Filters extends ConsumerWidget {
  const _Filters({
    required this.statuses,
    required this.stats,
    required this.query,
    required this.field,
  });

  final bool statuses;
  final LibraryStats stats;
  final LibraryQuery query;
  final Widget field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final notifier = ref.read(libraryQueryProvider.notifier);
    void open() => showRefineSheet(context, const _RefineSheet());
    final active = <ActiveFilter>[
      if (query.ownedOnly)
        ActiveFilter(
          label: l.filterOwned,
          icon: Icons.shopping_bag_rounded,
          onRemove: () => notifier.setOwnedOnly(false),
        ),
      if (query.maxHours case final hours?)
        ActiveFilter(
          label: l.filterUpTo(formatHours(hours.toDouble())),
          icon: Icons.hourglass_bottom_rounded,
          onRemove: () => notifier.toggleMaxHours(hours),
        ),
      for (final x in PlatformFamily.values)
        if (query.families.contains(x))
          ActiveFilter(
            label: x.label,
            icon: Icons.sports_esports_rounded,
            onRemove: () => notifier.toggleFamily(x),
          ),
      for (final g in query.genres)
        ActiveFilter(
          label: l.genre(g),
          icon: genreIcon(g),
          onRemove: () => notifier.toggleGenre(g),
        ),
      if (query.sort != LibrarySort.recientes)
        ActiveFilter(
          label: l.sort(query.sort),
          icon: Icons.sort_rounded,
          onRemove: () => notifier.setSort(LibrarySort.recientes),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldWithFilters(
              field: field,
              trailing: [
                FilterSquare(
                  count: active.length,
                  accent: AppColors.seron,
                  onTap: open,
                ),
              ],
            ),
            Unfold(
              child: active.isEmpty
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: RefineBar(
                        withButton: false,
                        accent: AppColors.seron,
                        hint: l.filtersTitle,
                        onOpen: open,
                        onClear: notifier.clearNarrowing,
                        active: active,
                      ),
                    ),
            ),
            if (statuses) ...[
              const SizedBox(height: AppSpacing.md),
              LibraryStatusStrip<GameStatus>(
                selected: query.status,
                onSelect: notifier.setStatus,
                items: [
                  (
                    value: null,
                    label: l.filterAll,
                    icon: Icons.grid_view_rounded,
                    color: AppColors.seron,
                    count: stats.total,
                  ),
                  for (final s in _shelfOrder)
                    (
                      value: s,
                      label: l.statusPlural(s),
                      icon: s.icon,
                      color: s.color,
                      count: stats.count(s),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The library's filters at once: the order, how long, the consoles, the
/// genres, only the ones the Controller has, and (all together) covers or a
/// list. They add up, and each tap shows at once.
class _RefineSheet extends ConsumerWidget {
  const _RefineSheet({this.shelf});

  /// The one shelf behind the sheet; none, the whole library.
  final GameStatus? shelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final query = ref.watch(libraryQueryProvider);
    final notifier = ref.read(libraryQueryProvider.notifier);
    final shelves = ref.watch(tsukiShelvesProvider);
    final layout = ref.watch(libraryLayoutProvider);
    const accent = AppColors.seron;
    final kinds = ref.watch(gameKindsProvider);
    final times = ref.watch(libraryTimesProvider).value ?? const {};
    // What's behind the sheet, counted as it's shown there.
    final behind = shelf != null
        ? query.copyWith(status: shelf, search: '')
        : shelves
        ? query.copyWith(status: null)
        : query;
    final found = behind
        .apply(ref.watch(gamesProvider).value ?? const [], times: times)
        .length;
    return RefineSheet(
      canClear: query.narrowing > 0 || query.sort != LibrarySort.recientes,
      onClear: notifier.clearNarrowing,
      found: l.foundWorlds(found),
      sections: [
        RefineSection(
          title: l.filterSort,
          icon: Icons.sort_rounded,
          accent: accent,
          child: RefineChoices(
            children: [
              for (final s in LibrarySort.values)
                RefineChip(
                  label: l.sort(s),
                  icon: _sortIcon(s),
                  accent: accent,
                  selected: query.sort == s,
                  onTap: () => notifier.setSort(s),
                ),
            ],
          ),
        ),
        // Only once some time is known: without any, nothing would fit.
        if (times.isNotEmpty || query.maxHours != null)
          RefineSection(
            title: l.filterTimeLeft,
            icon: Icons.hourglass_bottom_rounded,
            accent: accent,
            child: RefineChoices(
              children: [
                for (final h in LibraryQuery.lengths)
                  RefineChip(
                    label: l.filterUpTo(formatHours(h.toDouble())),
                    accent: accent,
                    selected: query.maxHours == h,
                    onTap: () => notifier.toggleMaxHours(h),
                  ),
              ],
            ),
          ),
        // One console or one genre in the whole library is no choice.
        if (kinds.families.length > 1 || query.families.isNotEmpty)
          RefineSection(
            title: l.filterPlatform,
            icon: Icons.sports_esports_rounded,
            accent: accent,
            child: RefineChoices(
              children: [
                for (final x in PlatformFamily.values)
                  if (kinds.families.contains(x) || query.families.contains(x))
                    RefineChip(
                      label: x.label,
                      leading: PlatformGlyph(x, size: 16),
                      accent: accent,
                      selected: query.families.contains(x),
                      onTap: () => notifier.toggleFamily(x),
                    ),
              ],
            ),
          ),
        if (kinds.genres.length > 1 || query.genres.isNotEmpty)
          RefineSection(
            title: l.filterGenre,
            icon: Icons.category_rounded,
            accent: accent,
            child: RefineChecks(
              children: [
                for (final g in Catalog.genres)
                  if (kinds.genres.contains(g) || query.genres.contains(g))
                    RefineCheck(
                      label: l.genre(g),
                      icon: genreIcon(g),
                      accent: accent,
                      checked: query.genres.contains(g),
                      onTap: () => notifier.toggleGenre(g),
                    ),
              ],
            ),
          ),
        RefineSection(
          title: l.filterOwned,
          icon: Icons.shopping_bag_rounded,
          accent: accent,
          child: RefineChecks(
            children: [
              RefineCheck(
                label: l.filterOwnedOnly,
                icon: Icons.shopping_bag_rounded,
                accent: accent,
                checked: query.ownedOnly,
                onTap: () => notifier.setOwnedOnly(!query.ownedOnly),
              ),
            ],
          ),
        ),
        if (!shelves)
          RefineSection(
            title: l.libraryLayoutSection,
            icon: Icons.view_quilt_rounded,
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RefineChoices(
                  children: [
                    RefineChip(
                      label: l.libraryLayoutCovers,
                      icon: Icons.grid_view_rounded,
                      accent: accent,
                      selected: layout == LibraryLayout.covers,
                      onTap: () => setLibraryLayout(ref, LibraryLayout.covers),
                    ),
                    RefineChip(
                      label: l.libraryLayoutSpines,
                      icon: Icons.view_week_rounded,
                      accent: accent,
                      selected: layout == LibraryLayout.spines,
                      onTap: () => setLibraryLayout(ref, LibraryLayout.spines),
                    ),
                    RefineChip(
                      label: l.libraryLayoutList,
                      icon: Icons.view_agenda_rounded,
                      accent: accent,
                      selected: layout == LibraryLayout.list,
                      onTap: () => setLibraryLayout(ref, LibraryLayout.list),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                RefineChecks(
                  children: [
                    RefineCheck(
                      label: l.libraryGroupByStatus,
                      icon: Icons.segment_rounded,
                      accent: accent,
                      checked: ref.watch(tsukiGroupedProvider),
                      onTap: () =>
                          setTsukiGrouped(ref, !ref.read(tsukiGroupedProvider)),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The statuses around [game], held (its [cover] rising from [from]), and
/// "Más" for the whole sheet.
void _gameArc(
  BuildContext context,
  WidgetRef ref,
  Game game,
  Rect from,
  ArcFinger finger, {
  required Widget cover,
  Rect? Function(GameStatus status, Game moved)? flyTo,
}) {
  final l = context.l;
  const statuses = kStatusOrder;
  final actions = ref.read(libraryActionsProvider);
  final clock = ref.read(clockProvider);
  final page = pageOf(context);
  showStatusArc(
    context,
    from: from,
    finger: finger,
    accent: AppColors.seron,
    hint: l.statusArcHint,
    cover: cover,
    options: [
      for (final s in statuses)
        ArcOption(
          icon: s.icon,
          color: s.color,
          label: l.status(s),
          current: s == game.status,
        ),
      ArcOption(
        icon: Icons.tune_rounded,
        color: AppColors.luna,
        label: l.statusArcMore,
        flies: false,
      ),
    ],
    flyTo: flyTo == null
        ? null
        : (i) => i < statuses.length
              ? flyTo(statuses[i], game.withStatus(statuses[i], clock()))
              : null,
    onPick: (i) {
      if (i >= statuses.length) {
        if (context.mounted) showStatusSheet(context, ref, game);
        return;
      }
      final before = game;
      final to = statuses[i];
      shelfLanding.value = game.id;
      actions.setStatusOf(game.id, to);
      if (!page.mounted) return;
      showGlassSnack(
        page,
        l.shelfMovedTo(game.title, l.statusPlural(to)),
        icon: to.icon,
        action: l.undo,
        onAction: () => actions.edit(
          before.id,
          (g) => g.takenBack(before, before.withStatus(to, clock())),
        ),
      );
    },
  );
}

/// The covers of [games] in rows of three, as a sliver that ends [bottom]
/// above the screen's foot.
Widget _gameGrid(
  BuildContext context,
  List<Game> games,
  ArrivalWindow arrival, {
  required bool showStatus,
  required double bottom,
}) => SliverPadding(
  padding: EdgeInsets.fromLTRB(
    AppSpacing.page,
    AppSpacing.md,
    AppSpacing.page,
    bottom,
  ),
  sliver: SliverByWidth(
    builder: (context, w) {
      // Three on a phone, more on a tablet, as Buscar.
      final cols = posterColumns(w);
      final tile = (w - (cols - 1) * AppSpacing.md) / cols;
      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          mainAxisSpacing: AppSpacing.lg,
          crossAxisSpacing: AppSpacing.md,
          mainAxisExtent: GameGridTile.heightFor(context, tile),
        ),
        itemCount: games.length,
        itemBuilder: (context, i) => Arrive(
          key: ValueKey(games[i].id),
          // Over the view it replaces: no empty moment between them.
          from: 0.3,
          play: arrival.open(),
          delay: Duration(milliseconds: i.clamp(0, 12) * 30),
          rise: 0.08,
          child: ShelfLanding(
            id: games[i].id,
            child: GameGridTile(
              game: games[i],
              width: tile,
              showStatus: showStatus,
            ),
          ),
        ),
      );
    },
  ),
);

/// [games] as shelves of spines, a spine as thick as the hours in it.
Widget _gameSpines(
  BuildContext context,
  WidgetRef ref,
  List<Game> games,
  ArrivalWindow arrival, {
  required double bottom,
  double top = AppSpacing.lg,
}) {
  final l = context.l;
  return SpineShelf<Game>(
    items: games,
    idOf: (g) => g.id,
    arrival: arrival,
    bottom: bottom,
    top: top,
    accent: AppColors.seron,
    pictureAspect: kCoverAspect,
    spineOf: (g) => Spine(
      title: g.title,
      color: g.status.color,
      icon: g.status.icon,
      // A long world, a thick spine: 100 hours and more, the thickest.
      weight: math.log(1 + g.hours) / math.log(101),
      semantics: [
        g.title,
        l.status(g.status),
        if (g.hours > 0) formatHours(g.hours),
      ].join(', '),
      picture: (h) => DecoratedBox(
        decoration: BoxDecoration(color: gameHue(g).withValues(alpha: 0.5)),
        child: CoverImage(
          url: sizedCoverUrl(g.coverUrl, h * kCoverAspect),
          width: h * kCoverAspect,
          height: h,
        ),
      ),
    ),
    onHold: (g, from, finger, face) =>
        _gameArc(context, ref, g, from, finger, cover: face),
    panelOf: (context, g, close) => _GamePanel(game: g, onClose: close),
  );
}

/// A spine lifted: its cover (the way to its ficha), its status and how
/// far it has gone.
class _GamePanel extends StatelessWidget {
  const _GamePanel({required this.game, required this.onClose});

  final Game game;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final status = game.status;
    final facts = [
      if (game.hours > 0) formatHours(game.hours),
      if (game.platform != null) l.platform(game.platform!),
    ].join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Pressable(
          radius: 9.2,
          onTap: () => _openGame(context, game),
          child: GameCover(
            game: game,
            width: 92,
            heroTag: 'cover-${game.id}',
            dimAbandoned: false,
          ),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      game.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.body + 1,
                        weight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onClose,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.sm,
                        bottom: AppSpacing.sm,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.lunaFaint,
                        semanticLabel: MaterialLocalizations.of(context)
                            .closeButtonTooltip,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(status.icon, size: 14, color: status.color),
                  const SizedBox(width: 6),
                  Text(
                    l.status(status),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      weight: FontWeight.w600,
                      color: status.color,
                    ),
                  ),
                ],
              ),
              if (facts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  facts,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.ui(
                    size: AppFontSize.caption,
                    color: AppColors.lunaDim,
                  ),
                ),
              ],
              if (status == GameStatus.jugando && game.progress > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: GlowProgress(
                        value: game.progress / 100,
                        height: 3,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      formatPercent(game.progress),
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaDim,
                      ),
                    ),
                  ],
                ),
              ],
              if (game.rating != null) ...[
                const SizedBox(height: AppSpacing.sm),
                RatingStars(rating: game.rating, size: 12),
              ],
              const SizedBox(height: AppSpacing.md),
              SeeAll(
                label: l.movieOpen,
                color: AppColors.seron,
                onTap: () => _openGame(context, game),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The sheet to put the worlds being played in the Controller's order: all of
/// them, as they have them, whatever the library is filtered or sorted by.
/// Kept without the ones a filter hides, those would lose their place.
void _prioritize(BuildContext context, WidgetRef ref) {
  final l = context.l;
  showPrioritySheet<Game>(
    context,
    items: ref.read(nowPlayingListProvider),
    idOf: (g) => g.id,
    accent: AppColors.seron,
    rowOf: (g) => PriorityRow(
      title: g.title,
      picture: GameCover(game: g, width: 40, dimAbandoned: false),
      detail: g.hours > 0 ? formatHours(g.hours) : l.status(g.status),
    ),
    onOrder: ref.read(tsukiPlayingOrderProvider.notifier).set,
  );
}

/// One status of the library: its name, how many worlds (and how many the
/// Controller has, a filter on this shelf), the hours in them, "Ver todo",
/// who's waited longest (Pendientes), and its covers in a row.
class _GameShelf extends ConsumerStatefulWidget {
  const _GameShelf({
    super.key,
    required this.status,
    required this.games,
    required this.anchors,
  });

  final GameStatus status;
  final List<Game> games;
  final ShelfAnchors anchors;

  @override
  ConsumerState<_GameShelf> createState() => _GameShelfState();
}

class _GameShelfState extends ConsumerState<_GameShelf> {
  /// Only the ones the Controller has, on this shelf.
  var _owned = false;

  /// Each world's tile as last made, with the world and width it was made
  /// for: the shelf made again (one world moved) builds again only the
  /// tiles whose world changed.
  final _tiles = <String, (Game, double, Widget)>{};

  Widget _tile(Game game, double width) {
    final made = _tiles[game.id];
    if (made != null && made.$1 == game && made.$2 == width) return made.$3;
    final tile = ShelfLanding(
      key: ValueKey(game.id),
      id: game.id,
      child: GameGridTile(
        game: game,
        width: width,
        showStatus: false,
        flyTo: widget.anchors.slotFor,
      ),
    );
    _tiles[game.id] = (game, width, tile);
    return tile;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tiles.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final all = widget.games;
    final owned = all.where((g) => g.owned).length;
    // Only when it picks some and not all; gone, its filter goes too.
    final can = owned > 0 && owned < all.length;
    final only = can && _owned;
    final games = only
        ? [
            for (final g in all)
              if (g.owned) g,
          ]
        : all;
    final hours = games.fold<double>(0, (a, g) => a + g.hours);
    if (_tiles.length > games.length) {
      final ids = {for (final g in games) g.id};
      _tiles.removeWhere((id, _) => !ids.contains(id));
    }
    final now = ref.watch(clockProvider)();
    final notYet = ref.watchLive(notOutYetProvider) ?? const {};
    final waiting = widget.status == GameStatus.pendiente
        ? longestWaiting(
            games.where((g) => !notYet.contains(g.id)),
            (g) => g.addedAt,
            now,
          )
        : null;
    return LibraryShelf(
      title: l.statusPlural(widget.status),
      accent: AppColors.seron,
      seeAll: l.movieShelfSeeAll,
      onSeeAll: () => context.push('/biblioteca/mundos/${widget.status.name}'),
      counts: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShelfCount(
            icon: Icons.videogame_asset_rounded,
            text: '${all.length}',
            label: l.worldsCount(all.length),
          ),
          if (owned > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            ShelfCount(
              icon: Icons.shopping_bag_rounded,
              text: '$owned',
              label: '${l.filterOwned}, $owned',
              accent: AppColors.comprado,
              selected: only,
              onTap: can ? () => setState(() => _owned = !_owned) : null,
            ),
          ],
          if (hours > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            ShelfCount(
              icon: Icons.schedule_rounded,
              text: formatHours(hours),
              label: formatHours(hours),
            ),
          ],
        ],
      ),
      // Under the name, so the counts keep their size beside it.
      footer: widget.status == GameStatus.jugando && all.length > 1
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: Transform.translate(
                offset: const Offset(-8, 0),
                child: ShelfCount(
                  icon: Icons.swap_vert_rounded,
                  text: l.priorityAction,
                  label: l.priorityTitle,
                  accent: AppColors.seron,
                  onTap: () => _prioritize(context, ref),
                ),
              ),
            )
          : waiting == null
          ? null
          : ShelfWaiting(
              text: l.shelfWaitingSince(
                waiting.title,
                formatMonth(waiting.addedAt, now: now),
              ),
              accent: AppColors.seron,
              onTap: () => _openGame(context, waiting),
            ),
      anchors: widget.anchors,
      anchor: widget.status,
      // Where one moved here goes: its place in this order, if this
      // shelf's filters let it show.
      placeOf: (item) {
        final moved = item as Game;
        if (only && !moved.owned) return null;
        final order = libraryOrder(
          ref.read(libraryQueryProvider).copyWith(status: null, search: ''),
          [
            for (final g in games)
              if (g.id != moved.id) g,
            moved,
          ],
          ref.read(tsukiPlayingOrderProvider),
          times: ref.read(sortTimesProvider),
        );
        final i = order.indexWhere((g) => g.id == moved.id);
        return i < 0 ? null : i;
      },
      rowKey: only,
      itemKey: (i) => games[i].id,
      itemCount: games.length,
      tileHeight: GameGridTile.heightFor,
      posterHeight: (w) => w / kCoverAspect,
      itemBuilder: (context, i, width) => _tile(games[i], width),
    );
  }
}

/// "Para esta noche" in Tsuki: the worlds under way, then the ones
/// waiting, those already the Controller's first.
class _Tonight extends ConsumerWidget {
  const _Tonight({required this.games});
  final List<Game> games;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    ref.watchLive(hourTurnProvider);
    final now = ref.watch(clockProvider)();
    final picks = tonightGames(
      games,
      now,
      notYet: ref.watchLive(notOutYetProvider) ?? const {},
    );
    if (picks.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        0,
      ),
      child: TonightCard(
        part: dayPartOf(now),
        accent: AppColors.seron,
        entries: [
          for (final p in picks)
            TonightEntry(
              cover: GameCover(
                game: p.item,
                width: TonightCard.coverWidth,
                dimAbandoned: false,
              ),
              title: p.item.title,
              icon: gameTonightReason(l, p, now).icon,
              reason: gameTonightReason(l, p, now).text,
              onTap: () => _openGame(context, p.item),
            ),
        ],
      ),
    );
  }
}

/// Why a world was picked, as its icon and its line: "Vas en 45 %".
({IconData icon, String text}) gameTonightReason(
  AppLocalizations l,
  TonightPick<Game> p,
  DateTime now,
) => switch (p.why) {
  TonightWhy.progress => (
    icon: Icons.sports_esports_rounded,
    text: l.tonightProgress(p.n ?? 0),
  ),
  TonightWhy.hours => (
    icon: Icons.schedule_rounded,
    text: l.tonightHours(formatHours(p.hours ?? 0)),
  ),
  TonightWhy.owned => (icon: Icons.shopping_bag_rounded, text: l.tonightOwned),
  TonightWhy.waiting => (
    icon: Icons.hourglass_bottom_rounded,
    text: l.tonightWaiting(formatMonth(p.since ?? now, now: now)),
  ),
  _ => (icon: Icons.sports_esports_rounded, text: l.tonightStarted),
};

/// A status's whole shelf, from its "Ver todo": the statuses as pills on
/// top to move between them, the filters in the corner, every cover in
/// rows of three.
class GameShelfScreen extends ConsumerStatefulWidget {
  const GameShelfScreen({super.key, required this.status});
  final GameStatus status;

  @override
  ConsumerState<GameShelfScreen> createState() => _GameShelfScreenState();
}

class _GameShelfScreenState extends ConsumerState<GameShelfScreen> {
  late var _status = widget.status;
  final _arrival = ArrivalWindow();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    // Tsuki's own: in Sunny, the library is the cinema.
    if (ref.watch(ambienteProvider) != Ambiente.tsuki) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.canPop()) context.pop();
      });
      return const SizedBox.shrink();
    }
    final all = ref.watch(gamesProvider).value ?? const <Game>[];
    final query = ref.watch(libraryQueryProvider);
    // The filters hold here too; the field's words stay with the library.
    final kept = libraryOrder(
      query.copyWith(status: null, search: ''),
      all,
      ref.watch(tsukiPlayingOrderProvider),
      times: ref.watch(sortTimesProvider),
    );
    final shown = [
      for (final g in kept)
        if (g.status == _status) g,
    ];
    int count(GameStatus s) => kept.where((g) => g.status == s).length;
    final on = query.narrowing + (query.sort != LibrarySort.recientes ? 1 : 0);
    return TabTopPage(
      title: l.statusPlural(_status),
      actions: [
        SizedBox.square(
          dimension: 48,
          child: FilterSquare(
            count: on,
            accent: AppColors.seron,
            onTap: () => showRefineSheet(context, _RefineSheet(shelf: _status)),
          ),
        ),
      ],
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: ShelfPills(
              top: TabTopPage.topOf(context),
              pills: [
                for (final st in _shelfOrder)
                  if (count(st) > 0 || st == _status)
                    GlassChip(
                      label: l.statusPlural(st),
                      icon: st.icon,
                      color: st.color,
                      count: count(st),
                      selected: st == _status,
                      onTap: () => setState(() => _status = st),
                    ),
              ],
            ),
          ),
          if (shown.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _NoResults(filtered: query.narrowing > 0),
            )
          else
            _gameGrid(
              context,
              shown,
              _arrival,
              showStatus: false,
              bottom: navBarClearance(context),
            ),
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
        ? ref.watchLive(
            releaseCacheProvider.select((c) {
              final r = c.forGame(game);
              return (date: r?.date, precision: r?.gameDay);
            }),
          )
        : null;
    final day = release?.date;
    final coming =
        day != null &&
        day.isAfter(DateUtils.dateOnly(ref.read(clockProvider)()));
    return GestureDetector(
      onLongPress: () => showStatusSheet(context, ref, game),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        tint: game.status == GameStatus.jugando ? AppColors.seron : null,
        glow: game.status == GameStatus.jugando ? 0.35 : 0,
        onTap: () => _openGame(context, game),
        child: Row(
          children: [
            GameCover(
              game: game,
              width: 54,
              heroTag: 'cover-${game.id}',
              dimAbandoned: false,
            ),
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
                      Expanded(
                        // On to a second line with large letters.
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusPill(game.status, compact: true),
                            if (coming)
                              Text(
                                release!.precision!.vague
                                    ? vagueDate(
                                        context.l,
                                        day,
                                        release.precision!,
                                      )
                                    : context.l.estrenoComing(formatDay(day)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppFonts.ui(
                                  size: AppFontSize.caption,
                                  color: AppColors.seron,
                                ),
                              ),
                            if (game.owned)
                              Icon(
                                Icons.shopping_bag_rounded,
                                size: 13,
                                color: AppColors.comprado.withValues(
                                  alpha: 0.85,
                                ),
                                semanticLabel: context.l.ownedOn,
                              ),
                            if (game.hours > 0)
                              Text(
                                formatHours(game.hours),
                                style: AppFonts.ui(
                                  size: AppFontSize.caption,
                                  color: AppColors.lunaFaint,
                                ),
                              ),
                          ],
                        ),
                      ),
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

/// One world as a cover: large, with its status in the corner (where
/// statuses mix), and under it the title with how far along, the hours or
/// the stars. Tap opens it; held, the statuses open in an arc around it.
class GameGridTile extends ConsumerWidget {
  const GameGridTile({
    super.key,
    required this.game,
    required this.width,
    this.showStatus = true,
    this.flyTo,
  });

  final Game game;

  /// The cover's width: the grid's column.
  final double width;

  /// Its status in the corner: only where covers of several statuses mix.
  final bool showStatus;

  /// Where a status's shelf takes it, for the cover to fly there when it's
  /// moved; null where there are no shelves.
  final Rect? Function(GameStatus status, Game moved)? flyTo;

  /// Its height at [width]: the cover at its own shape, then a line of
  /// title and one of what it is to the Controller.
  static double heightFor(BuildContext context, double width) {
    final scale = MediaQuery.textScalerOf(context);
    return width / kCoverAspect +
        AppSpacing.sm +
        scale.scale(AppFontSize.body) * 1.25 +
        scale.scale(AppFontSize.caption) * 1.4 +
        6;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final status = game.status;
    // Waiting, and not begun: how long its story is, once IGDB says.
    final story = status == GameStatus.pendiente && game.hours == 0
        ? ref.watchLive(
            libraryTimesProvider.select(
              (v) => v.value?[game.igdbId ?? -1]?.main,
            ),
          )
        : null;
    final caption = status == GameStatus.jugando && game.progress > 0
        ? [
            formatPercent(game.progress),
            if (game.hours > 0) formatHours(game.hours),
          ].join(' · ')
        : game.rating != null
        ? null
        : game.hours > 0
        ? formatHours(game.hours)
        : story != null
        ? l.storyLength(formatHours(story))
        : game.platform != null
        ? l.platform(game.platform!)
        // In a shelf its status is the shelf's name: nothing to repeat.
        : showStatus
        ? l.status(status)
        : '';
    return Semantics(
      button: true,
      label: [
        game.title,
        l.status(status),
        if (game.hours > 0) formatHours(game.hours),
        if (status == GameStatus.jugando) formatPercent(game.progress),
        if (game.rating != null) l.starsA11y(ratingText(context, game.rating!)),
        if (game.owned) l.ownedOn,
      ].join(', '),
      excludeSemantics: true,
      child: ArcHold(
        aspect: kCoverAspect,
        onOpen: (from, finger) => _gameArc(
          context,
          ref,
          game,
          from,
          finger,
          cover: GameCover(game: game, width: from.width, dimAbandoned: false),
          flyTo: flyTo,
        ),
        child: Pressable(
          radius: width * 0.1,
          onTap: () => _openGame(context, game),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  // Every cover alike, whatever its status.
                  GameCover(
                    game: game,
                    width: width,
                    heroTag: 'cover-${game.id}',
                    dimAbandoned: false,
                  ),
                  if (showStatus)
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

class _NoResults extends ConsumerWidget {
  const _NoResults({required this.filtered, this.search = ''});

  /// Filters are on: maybe they're what leaves nothing.
  final bool filtered;

  /// The words in the field.
  final String search;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: EdgeInsets.only(bottom: navBarClearance(context)),
    child: NothingHere(
      text: context.l.noWorldsHere,
      onClear: filtered
          ? ref.read(libraryQueryProvider.notifier).clearFilters
          : null,
      onSearch: search.isEmpty
          ? null
          : () {
              ref.read(searchTextProvider.notifier).lookFor(search);
              context.go('/buscar');
            },
    ),
  );
}
