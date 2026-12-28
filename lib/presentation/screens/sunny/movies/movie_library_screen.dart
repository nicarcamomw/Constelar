import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../widgets/sliver_fade.dart';
import '../../../widgets/glow.dart';
import '../../../widgets/arrive.dart';
import '../../../widgets/sliver_by_width.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_query.dart';
import '../../../../domain/sunny/movie_result.dart' show MovieGenres;
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../state/ambiente_providers.dart';
import '../../../state/estrenos_providers.dart' show notOutYetProvider;
import '../../../state/movie_providers.dart';
import '../../../state/live_watch.dart';
import '../../../../domain/ambiente/ambiente.dart';
import '../../../widgets/glass/glass.dart';
import '../../../widgets/estrenos/estrenos_section.dart';
import '../../../widgets/glass/glass_controls.dart';
import 'movie_filters_bar.dart' show movieEraName;
import 'movie_grid.dart' show PosterSkeleton, posterColumns;
import 'movie_visuals.dart';
import '../../../widgets/search/refine.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/hero_flight.dart';
import '../../../widgets/nothing_here.dart';
import '../../../widgets/library/shelves.dart';
import '../../../widgets/library/priority_sheet.dart';
import '../../../widgets/library/spine_shelf.dart';
import '../../../widgets/library/status_groups.dart';
import '../../../widgets/library/status_arc.dart';
import '../../../widgets/library/tonight_card.dart';
import '../../../../domain/logic/tonight.dart';
import '../../../state/library_providers.dart'
    show clockProvider, hourTurnProvider;
import '../../../widgets/world_card.dart';

/// Biblioteca in Sunny: the Controller's cinema.
class MovieLibraryScreen extends ConsumerStatefulWidget {
  const MovieLibraryScreen({super.key});

  @override
  ConsumerState<MovieLibraryScreen> createState() => _MovieLibraryScreenState();
}

class _MovieLibraryScreenState extends ConsumerState<MovieLibraryScreen> {
  final _arrival = ArrivalWindow();
  final _anchors = ShelfAnchors();
  late final TextEditingController _search;

  // Each shelf as last made, kept while its movies are the same ones: a
  // change elsewhere rebuilds only the shelves it touched.
  final _shelves = <MovieStatus, (List<Movie>, Widget)>{};
  (List<Movie>, String?, Widget)? _tonightMade;

  Widget _shelf(MovieStatus st, List<Movie> list) {
    final made = _shelves[st];
    if (made != null && listEquals(made.$1, list)) return made.$2;
    final w = _Shelf(
      key: ValueKey(st),
      status: st,
      movies: list,
      anchors: _anchors,
    );
    _shelves[st] = (list, w);
    return w;
  }

  Widget _tonight(List<Movie> movies, String? topGenre) {
    final made = _tonightMade;
    if (made != null && made.$2 == topGenre && listEquals(made.$1, movies)) {
      return made.$3;
    }
    final w = _Tonight(movies: movies, topGenre: topGenre);
    _tonightMade = (movies, topGenre, w);
    return w;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shelves.clear();
    _tonightMade = null;
  }

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(movieQueryProvider).search);
  }

  @override
  void dispose() {
    _search.dispose();
    _anchors.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Searched from elsewhere (a genre in the sky): the field says so too.
    ref.listen(movieQueryProvider.select((q) => q.search), (_, search) {
      if (search != _search.text) _search.text = search;
    });
    final l = context.l;
    final movies = ref.watchLive(moviesProvider);
    final loaded = movies.hasValue;
    final all = movies.value ?? const <Movie>[];
    final stats = ref.watchLive(movieStatsProvider);
    final query = ref.watchLive(movieQueryProvider);
    final top = MediaQuery.paddingOf(context).top;
    final empty = loaded && all.isEmpty;
    final genres = ref.watchLive(movieKindsProvider).genres;
    final shelves = ref.watchLive(libraryShelvesProvider);
    // By shelves every status at once (each picked inside its own); as a
    // grid, the status its pills pick.
    final shown = movieLibraryOrder(
      shelves ? query.copyWith(status: null) : query,
      all,
      ref.watchLive(sunnyWatchingOrderProvider),
    );
    final searching = query.search.trim().isNotEmpty;
    final spines = ref.watchLive(librarySpinesProvider);
    final folded = ref.watchLive(sunnyFoldedProvider);
    // All together, every status: each in its own part, if so chosen.
    final grouped =
        (searching || !shelves) &&
        query.status == null &&
        ref.watchLive(sunnyGroupedProvider);
    // [movies] all together, as posters or spines.
    List<Widget> together(
      List<Movie> movies, {
      required bool showStatus,
      double? bottom,
    }) => spines
        ? [
            _movieSpines(
              context,
              ref,
              movies,
              _arrival,
              bottom: bottom,
              // Under its status's title: close to it.
              top: showStatus ? AppSpacing.lg : AppSpacing.xs,
            ),
          ]
        : _grid(
            context,
            movies,
            _arrival,
            showStatus: showStatus,
            bottom: bottom,
          );

    // By status, its titles stay at the top: under the status bar, not
    // behind it.
    return Padding(
      padding: EdgeInsets.only(top: grouped ? top : 0),
      child: CustomScrollView(
        // Its own place kept: back from the other ambiente, it's where it
        // was left.
        key: const PageStorageKey('sunny:biblioteca'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          // Who she is: the title, what lights Sunny and the numbers.
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              (grouped ? 0 : top) + AppSpacing.lg,
              AppSpacing.page,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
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
                      // By shelves or as one grid: how the library is laid out.
                      if (!empty) ...[
                        const SizedBox(width: AppSpacing.sm),
                        ViewSquare(
                          shelves: shelves,
                          color: SunnyColors.sol,
                          label: shelves ? l.movieViewShelves : l.movieViewGrid,
                          onTap: () => setLibraryShelves(ref, !shelves),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l.movieLibrarySubtitle,
                    style: AppFonts.ui(color: AppColors.lunaDim),
                  ),
                  if (!empty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _Stats(stats: stats),
                  ],
                ],
              ),
            ),
          ),
          if (!empty) ...[
            const SliverToBoxAdapter(child: EstrenosSection()),
            // Everything that picks what the grid shows, right above it.
            SliverToBoxAdapter(
              child: _Filters(
                statuses: !shelves,
                all: all,
                query: query,
                genres: genres,
                field: GlassTextField(
                  controller: _search,
                  hint: l.movieSearchLibrary,
                  icon: Icons.search_rounded,
                  textInputAction: TextInputAction.search,
                  onChanged: ref.read(movieQueryProvider.notifier).setSearch,
                  suffix: query.search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l.close,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.lunaFaint,
                          ),
                          onPressed: () {
                            _search.clear();
                            ref.read(movieQueryProvider.notifier).setSearch('');
                          },
                        ),
                ),
              ),
            ),
          ],
          if (!loaded)
            const PosterSkeleton()
          else if (empty)
            const SliverFillRemaining(hasScrollBody: false, child: _Empty())
          else if (shown.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _NoResults(
                filtered:
                    query.narrowing > 0 || (!shelves && query.status != null),
                search: query.search.trim(),
              ),
            )
          // As a grid, or words in the field: one grid of what's shown.
          // All together, by status: a part for each, folding away.
          else if (grouped) ...[
            for (final st in MovieStatus.forSeries)
              if (shown.where((m) => m.status == st).toList() case final list
                  when list.isNotEmpty)
                StatusGroup(
                  key: ValueKey(st),
                  title: shelfTitle(l, st),
                  count: list.length,
                  icon: st.icon,
                  color: st.color,
                  folded: folded.contains(st.name),
                  onToggle: () =>
                      ref.read(sunnyFoldedProvider.notifier).toggle(st.name),
                  pinnedColor: SunnyColors.ocaso.withValues(alpha: 0.94),
                  action: st == MovieStatus.viendo && list.length > 1
                      ? PriorityButton(onTap: () => _prioritize(context, ref))
                      : null,
                  body: () => SliverMainAxisGroup(
                    slivers: together(
                      list,
                      showStatus: false,
                      bottom: AppSpacing.md,
                    ),
                  ),
                ),
            SliverToBoxAdapter(
              child: SizedBox(height: navBarClearance(context)),
            ),
          ] else if (searching || !shelves)
            // Its status in the corner only where statuses mix. Words typed:
            // the list arrives tile by tile (Arrive); cleared, the shelves
            // fade back in, never from empty.
            SliverMainAxisGroup(
              slivers: together(
                shown,
                showStatus: searching || query.status == null,
              ),
            )
          else
            SliverFadeIn(
              key: const ValueKey(#shelves),
              from: 0.3,
              sliver: SliverMainAxisGroup(
                slivers: [
                  // A few picked for now, each with its reason.
                  SliverToBoxAdapter(child: _tonight(shown, stats.topGenre)),
                  for (final st in MovieStatus.forSeries)
                    if (shown.where((m) => m.status == st).toList()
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
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.stats});
  final MovieStats stats;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget cell(String value, String label, Color color) => Expanded(
      child: Column(
        children: [
          GlowText(
            value,
            style: AppFonts.display(size: AppFontSize.headline)
                .copyWith(color: color),
            glow: color.withValues(alpha: 0.5),
          ),
          Text(label, style: AppFonts.label()),
        ],
      ),
    );
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.3,
      onTap: () => context.push('/cine'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md - 2,
      ),
      child: Column(
        children: [
          Row(
            children: [
              cell('${stats.seen}', l.movieStatSeen, SunnyColors.sol),
              cell('${stats.toSee}', l.movieStatToSee, SunnyColors.lavanda),
              cell(
                worldHours(context, stats.minutes / 60)(stats.minutes / 60),
                l.movieStatHours,
                SunnyColors.corazon,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // One line under the numbers: what's most hers, and the way in.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              children: [
                if (stats.topGenre != null)
                  Expanded(
                    child: Text(
                      l.movieTopGenre(movieGenreName(l, stats.topGenre!)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaFaint,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                SeeAll(label: l.cineStatsOpen, color: SunnyColors.sol),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What the grid shows, the way Buscar picks it: the field with the
/// filters (order, genre) in a square beside it, movies or series in a
/// sliding bar, the filters that are on to take off, then one row of
/// statuses.
class _Filters extends ConsumerWidget {
  const _Filters({
    required this.statuses,
    required this.all,
    required this.query,
    required this.genres,
    required this.field,
  });

  /// The statuses as pills under it (the grid view).
  final bool statuses;
  final List<Movie> all;
  final MovieQuery query;
  final Set<String> genres;
  final Widget field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final notifier = ref.read(movieQueryProvider.notifier);
    final orderedGenres = [
      for (final g in MovieGenres.all)
        if (genres.contains(g)) g,
    ];
    final series = all.where((m) => m.isSeries).length;
    int count(MovieStatus s) => all.where((m) => m.status == s).length;
    // Films and series both kept: which to show is a choice.
    final mixed = series > 0 && series < all.length;
    void open() => showRefineSheet(
      context,
      _LibraryRefineSheet(
        genres: orderedGenres,
        kinds: mixed,
        layout: statuses,
      ),
    );
    final active = <ActiveFilter>[
      if (query.series case final only?)
        ActiveFilter(
          label: only ? l.movieKindSeries : l.movieKindMovies,
          icon: only ? Icons.live_tv_rounded : Icons.movie_rounded,
          onRemove: () => notifier.setSeries(null),
        ),
      if (query.again)
        ActiveFilter(
          label: l.movieAgain,
          icon: Icons.event_repeat_rounded,
          onRemove: () => notifier.setAgain(false),
        ),
      if (query.maxMinutes case final minutes?)
        ActiveFilter(
          label: l.filterUpTo(formatRuntimeShort(l, minutes)),
          icon: Icons.hourglass_bottom_rounded,
          onRemove: () => notifier.toggleMaxMinutes(minutes),
        ),
      if (query.era case final era?)
        ActiveFilter(
          label: movieEraName(l, era),
          icon: Icons.calendar_month_rounded,
          onRemove: () => notifier.toggleEra(era),
        ),
      for (final g in orderedGenres)
        if (query.genres.contains(g))
          ActiveFilter(
            label: movieGenreName(l, g),
            icon: Icons.theaters_rounded,
            onRemove: () => notifier.toggleGenre(g),
          ),
      if (query.sort != MovieSort.recientes)
        ActiveFilter(
          label: librarySortName(l, query.sort),
          icon: Icons.sort_rounded,
          onRemove: () => notifier.setSort(MovieSort.recientes),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldWithFilters(
                  field: field,
                  trailing: [
                    FilterSquare(
                      count: active.length,
                      accent: SunnyColors.sol,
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
                            accent: SunnyColors.sol,
                            hint: l.filtersTitle,
                            onOpen: open,
                            onClear: notifier.clearNarrowing,
                            active: active,
                          ),
                        ),
                ),
              ],
            ),
          ),
          if (statuses) ...[
            const SizedBox(height: AppSpacing.md),
            // Every status in sight at once, none behind a scroll: each its
            // icon and count, the chosen one opened to its name.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: LibraryStatusStrip<MovieStatus>(
                selected: query.status,
                onSelect: notifier.setStatus,
                items: [
                  (
                    value: null,
                    label: l.movieFilterAll,
                    icon: Icons.grid_view_rounded,
                    color: SunnyColors.sol,
                    count: all.length,
                  ),
                  // Por ver, Viendo, Vista, Abandonada: the empty ones stay out.
                  for (final s in MovieStatus.forSeries)
                    (
                      value: s,
                      label: s.label(l),
                      icon: s.icon,
                      color: s.color,
                      count: count(s),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The library's filters at once: films or series, the order and the
/// genres. Each tap filters the grid behind at once; no button to apply.
class _LibraryRefineSheet extends ConsumerWidget {
  const _LibraryRefineSheet({
    required this.genres,
    required this.kinds,
    required this.layout,
    this.shelf,
  });

  /// The one shelf behind the sheet; none, the whole library.
  final MovieStatus? shelf;

  /// All together (not by shelves): posters or spines is a choice.
  final bool layout;

  /// The genres the library has, in their usual order.
  final List<String> genres;

  /// Both films and series are kept: the choice between them shows.
  final bool kinds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final query = ref.watch(movieQueryProvider);
    final notifier = ref.read(movieQueryProvider.notifier);
    final spines = ref.watch(librarySpinesProvider);
    const accent = SunnyColors.sol;
    IconData sortIcon(MovieSort s) => switch (s) {
      MovieSort.recientes => Icons.history_rounded,
      MovieSort.titulo => Icons.sort_by_alpha_rounded,
      MovieSort.anio => Icons.calendar_month_rounded,
      MovieSort.nota => Icons.wb_sunny_rounded,
      MovieSort.corto => Icons.hourglass_bottom_rounded,
    };
    // Both ticked shows both; one of them can't be left with neither.
    final films = query.series != true, shows = query.series != false;
    final eras = ref.watch(movieKindsProvider).eras;
    // What's behind the sheet, counted as it's shown there.
    final behind = shelf != null
        ? query.copyWith(status: shelf, search: '')
        : layout
        ? query
        : query.copyWith(status: null);
    final found = behind
        .apply(ref.watch(moviesProvider).value ?? const [])
        .length;
    return RefineSheet(
      canClear: query.narrowing > 0 || query.sort != MovieSort.recientes,
      onClear: notifier.clearNarrowing,
      found: l.foundTitles(found),
      sections: [
        if (kinds)
          RefineSection(
            title: l.filterKind,
            icon: Icons.local_movies_rounded,
            accent: accent,
            child: RefineChecks(
              children: [
                RefineCheck(
                  label: l.movieKindMovies,
                  icon: Icons.movie_rounded,
                  accent: accent,
                  checked: films,
                  onTap: () =>
                      notifier.setSeries(films ? (shows ? true : false) : null),
                ),
                RefineCheck(
                  label: l.movieKindSeries,
                  icon: Icons.live_tv_rounded,
                  accent: accent,
                  checked: shows,
                  onTap: () =>
                      notifier.setSeries(shows ? (films ? false : true) : null),
                ),
              ],
            ),
          ),
        // Only with something marked (or with the filter still on).
        if (query.again || ref.watch(movieKindsProvider).again > 0)
          RefineSection(
            title: l.movieShelfVistas,
            icon: Icons.wb_sunny_rounded,
            accent: accent,
            child: RefineChecks(
              children: [
                RefineCheck(
                  label: l.movieAgain,
                  icon: Icons.event_repeat_rounded,
                  accent: accent,
                  checked: query.again,
                  onTap: () => notifier.setAgain(!query.again),
                ),
              ],
            ),
          ),
        RefineSection(
          title: l.filterSort,
          icon: Icons.sort_rounded,
          accent: accent,
          child: RefineChoices(
            children: [
              for (final s in MovieSort.values)
                RefineChip(
                  label: librarySortName(l, s),
                  icon: sortIcon(s),
                  accent: accent,
                  selected: query.sort == s,
                  onTap: () => notifier.setSort(s),
                ),
            ],
          ),
        ),
        RefineSection(
          title: l.filterLength,
          icon: Icons.hourglass_bottom_rounded,
          accent: accent,
          child: RefineChoices(
            children: [
              for (final m in MovieQuery.lengths)
                RefineChip(
                  label: l.filterUpTo(formatRuntimeShort(l, m)),
                  accent: accent,
                  selected: query.maxMinutes == m,
                  onTap: () => notifier.toggleMaxMinutes(m),
                ),
            ],
          ),
        ),
        // All from the same years: no choice to make.
        if (eras.length > 1 || query.era != null)
          RefineSection(
            title: l.filterEra,
            icon: Icons.history_toggle_off_rounded,
            accent: accent,
            child: RefineChoices(
              children: [
                for (final e in MovieQuery.eras)
                  if (eras.contains(e) || query.era == e)
                    RefineChip(
                      label: movieEraName(l, e),
                      icon: Icons.calendar_month_rounded,
                      accent: accent,
                      selected: query.era == e,
                      onTap: () => notifier.toggleEra(e),
                    ),
              ],
            ),
          ),
        if (layout)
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
                      selected: !spines,
                      onTap: () => setLibrarySpines(ref, false),
                    ),
                    RefineChip(
                      label: l.libraryLayoutSpines,
                      icon: Icons.view_week_rounded,
                      accent: accent,
                      selected: spines,
                      onTap: () => setLibrarySpines(ref, true),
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
                      checked: ref.watch(sunnyGroupedProvider),
                      onTap: () =>
                          setSunnyGrouped(ref, !ref.read(sunnyGroupedProvider)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (genres.isNotEmpty)
          RefineSection(
            title: l.filterGenre,
            icon: Icons.theaters_rounded,
            accent: accent,
            child: RefineChecks(
              children: [
                for (final g in genres)
                  RefineCheck(
                    label: movieGenreName(l, g),
                    accent: accent,
                    checked: query.genres.contains(g),
                    onTap: () => notifier.toggleGenre(g),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The covers of [movies] in rows of three, as a list of slivers that ends
/// clear of the nav bar.
List<Widget> _grid(
  BuildContext context,
  List<Movie> movies,
  ArrivalWindow arrival, {
  required bool showStatus,
  double? bottom,
}) => [
  SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.md,
      AppSpacing.page,
      bottom ?? navBarClearance(context),
    ),
    sliver: SliverByWidth(
      builder: (context, w) {
        // Three on a phone, more on a tablet, as Buscar.
        final cols = posterColumns(w);
        final tile = (w - (cols - 1) * AppSpacing.sm) / cols;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: AppSpacing.lg,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisExtent: _LibraryTile.heightFor(context, tile),
          ),
          itemCount: movies.length,
          itemBuilder: (context, i) => Arrive(
            key: ValueKey(movies[i].id),
            // Over the view it replaces: no empty moment between them.
            from: 0.3,
            play: arrival.open(),
            delay: Duration(milliseconds: i.clamp(0, 12) * 30),
            child: ShelfLanding(
              id: movies[i].id,
              child: _LibraryTile(movie: movies[i], showStatus: showStatus),
            ),
          ),
        );
      },
    ),
  ),
];

/// "2023 · 2h 22m", "2008 · 5 temp.": what's known of it. A series under
/// way: where it's at, "Cap. 12 de 24".
String movieFacts(AppLocalizations l, Movie movie) {
  if (movie.isSeries &&
      movie.status == MovieStatus.viendo &&
      (movie.episodes ?? 0) > 0) {
    return l.movieEpisodesOf(movie.episodesSeen, movie.episodes!);
  }
  return [
    if (movie.year != null) '${movie.year}',
    if (movie.isSeries && movie.seasons != null)
      l.movieSeasonsShort(movie.seasons!)
    else if (!movie.isSeries && movie.runtime != null && movie.runtime! > 0)
      formatRuntimeShort(l, movie.runtime!),
  ].join(' · ');
}

/// The statuses around [movie], held (its [cover] rising from [from]): the
/// one picked is where it goes, with a way back in the snack.
void _movieArc(
  BuildContext context,
  WidgetRef ref,
  Movie movie,
  Rect from,
  ArcFinger finger, {
  required Widget cover,
  Rect? Function(MovieStatus status, Movie moved)? flyTo,
}) {
  final l = context.l;
  final statuses = movie.isSeries
      ? MovieStatus.forSeries
      : MovieStatus.forMovies;
  final actions = ref.read(movieActionsProvider);
  final clock = ref.read(clockProvider);
  final page = pageOf(context);
  showStatusArc(
    context,
    from: from,
    finger: finger,
    accent: SunnyColors.sol,
    hint: l.statusArcHint,
    cover: cover,
    options: [
      for (final s in statuses)
        ArcOption(
          icon: s.icon,
          color: s.color,
          label: s.label(l, series: movie.isSeries),
          current: s == movie.status,
        ),
    ],
    // Where it lands, as it will be: its new status, touched now.
    flyTo: flyTo == null
        ? null
        : (i) => flyTo(statuses[i], movie.withStatus(statuses[i], clock())),
    onPick: (i) {
      final before = movie;
      final to = statuses[i];
      shelfLanding.value = movie.id;
      actions.setStatus(movie, to);
      if (!page.mounted) return;
      showSunnySnack(
        page,
        l.shelfMovedTo(movie.title, shelfTitle(l, to)),
        icon: to.icon,
        action: l.movieUndo,
        onAction: () =>
            actions.takeBack(before, before.withStatus(to, clock())),
      );
    },
  );
}

/// [movies] as shelves of spines: a long series, a thick one.
Widget _movieSpines(
  BuildContext context,
  WidgetRef ref,
  List<Movie> movies,
  ArrivalWindow arrival, {
  double? bottom,
  double top = AppSpacing.lg,
}) {
  final l = context.l;
  return SpineShelf<Movie>(
    items: movies,
    idOf: (m) => m.id,
    arrival: arrival,
    bottom: bottom ?? navBarClearance(context),
    top: top,
    accent: SunnyColors.sol,
    pictureAspect: 2 / 3,
    surface: SunnyColors.penumbra.withValues(alpha: 0.95),
    spineOf: (m) => Spine(
      title: m.title,
      color: m.status.color,
      icon: m.status.icon,
      weight: m.isSeries
          ? 0.45 + 0.55 * ((m.seasons ?? 1) - 1).clamp(0, 6) / 6
          : (((m.runtime ?? 110) - 80) / 120).clamp(0.0, 0.6),
      semantics: [
        m.title,
        m.isSeries ? l.movieSeriesBadge : l.movieMovieBadge,
        m.status.label(l, series: m.isSeries),
      ].join(', '),
      picture: (h) =>
          MoviePoster(url: m.posterUrl, title: m.title, width: h * 2 / 3),
    ),
    onHold: (m, from, finger, face) =>
        _movieArc(context, ref, m, from, finger, cover: face),
    panelOf: (context, m, close) => _MoviePanel(movie: m, onClose: close),
  );
}

/// A spine lifted: its poster (the way to its ficha), its status and what
/// it is.
class _MoviePanel extends StatelessWidget {
  const _MoviePanel({required this.movie, required this.onClose});

  final Movie movie;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final status = movie.status;
    final facts = movieFacts(l, movie);
    final tag = 'poster:${movie.id}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Pressable(
          radius: AppRadius.chip,
          onTap: () => openMovie(context, movie),
          child: LandingGlow(
            tag: tag,
            color: SunnyColors.sol,
            round: 0.08,
            child: Hero(
              tag: tag,
              flightShuttleBuilder: flyFromBelow,
              child: MoviePoster(
                url: movie.posterUrl,
                title: movie.title,
                width: 88,
              ),
            ),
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
                      movie.title,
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
                        semanticLabel: l.close,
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
                    status.label(l, series: movie.isSeries),
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      weight: FontWeight.w600,
                      color: status.color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  KindMark(
                    series: movie.isSeries,
                    color: AppColors.lunaDim,
                    size: 14,
                  ),
                  if (facts.isNotEmpty) ...[
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        facts,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (movie.seriesProgress case final p? when p > 0 && p < 1) ...[
                const SizedBox(height: AppSpacing.sm),
                GlowProgress(value: p, color: SunnyColors.sol, height: 3),
              ],
              if (movie.rating case final r?) ...[
                const SizedBox(height: AppSpacing.sm),
                SunRow(rating: r, size: 12),
              ],
              const SizedBox(height: AppSpacing.md),
              SeeAll(
                label: l.movieOpen,
                color: SunnyColors.sol,
                onTap: () => openMovie(context, movie),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A status as a shelf's title: "Por ver", "Vistas".
String shelfTitle(AppLocalizations l, MovieStatus s) => switch (s) {
  MovieStatus.porVer => l.movieShelfPorVer,
  MovieStatus.viendo => l.movieShelfViendo,
  MovieStatus.vista => l.movieShelfVistas,
  MovieStatus.abandonada => l.movieShelfAbandonadas,
};

/// The sheet to put what's being watched in the Controller's order: all of
/// it, as they have it, whatever the library is filtered or sorted by. Kept
/// without the ones a filter hides, those would lose their place.
void _prioritize(BuildContext context, WidgetRef ref) {
  final l = context.l;
  showPrioritySheet<Movie>(
    context,
    items: ref.read(nowWatchingListProvider),
    idOf: (m) => m.id,
    accent: SunnyColors.sol,
    lifted: SunnyColors.penumbra.withValues(alpha: 0.96),
    rowOf: (m) => PriorityRow(
      title: m.title,
      picture: MoviePoster(url: m.posterUrl, title: m.title, width: 40),
      detail: movieFacts(l, m),
    ),
    onOrder: ref.read(sunnyWatchingOrderProvider.notifier).set,
  );
}

/// One status of the library: its name, how many films and series (each
/// a filter on this shelf, when it holds both), "Ver todo", what's been
/// waiting longest (Por ver), and its covers in a row that slides.
class _Shelf extends ConsumerStatefulWidget {
  const _Shelf({
    super.key,
    required this.status,
    required this.movies,
    required this.anchors,
  });

  final MovieStatus status;
  final List<Movie> movies;
  final ShelfAnchors anchors;

  @override
  ConsumerState<_Shelf> createState() => _ShelfState();
}

class _ShelfState extends ConsumerState<_Shelf> {
  /// Only series (true) or only films (false) on this shelf; null both.
  bool? _series;

  /// Only what's marked to be seen again (Vistas).
  var _again = false;

  // Each cover as last made, kept while its movie and width are the same.
  final _tiles = <String, (Movie, double, Widget)>{};

  Widget _tile(Movie movie, double width) {
    final made = _tiles[movie.id];
    if (made != null && made.$1 == movie && made.$2 == width) return made.$3;
    final w = ShelfLanding(
      key: ValueKey(movie.id),
      id: movie.id,
      // The shelf says its status: no need on each cover.
      child: _LibraryTile(
        movie: movie,
        showStatus: false,
        flyTo: widget.anchors.slotFor,
      ),
    );
    _tiles[movie.id] = (movie, width, w);
    return w;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tiles.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final all = widget.movies;
    final shows = all.where((m) => m.isSeries).length;
    final films = all.length - shows;
    final both = shows > 0 && films > 0;
    // A kind gone from the shelf takes its filter with it.
    final only = both ? _series : null;
    final marked = all.where((m) => m.again).length;
    // Nothing marked any more: the filter goes with the last one.
    final again = _again && marked > 0;
    final movies = only == null && !again
        ? all
        : [
            for (final m in all)
              if ((only == null || m.isSeries == only) && (!again || m.again))
                m,
          ];
    void pick(bool series) =>
        setState(() => _series = _series == series ? null : series);
    Widget count(bool series, int n) => ShelfCount(
      icon: series ? Icons.live_tv_rounded : Icons.movie_rounded,
      text: '$n',
      label: '${series ? l.movieKindSeries : l.movieKindMovies}, $n',
      accent: SunnyColors.sol,
      selected: only == series,
      onTap: both ? () => pick(series) : null,
    );
    final now = ref.watch(clockProvider)();
    if (_tiles.length > all.length) {
      final ids = {for (final m in all) m.id};
      _tiles.removeWhere((id, _) => !ids.contains(id));
    }
    final notYet = ref.watchLive(notOutYetProvider) ?? const {};
    final waiting = widget.status == MovieStatus.porVer
        ? longestWaiting(
            movies.where((m) => !notYet.contains(m.id)),
            (m) => m.addedAt,
            now,
          )
        : null;
    return LibraryShelf(
      title: shelfTitle(l, widget.status),
      accent: SunnyColors.sol,
      seeAll: l.movieShelfSeeAll,
      onSeeAll: () => context.push('/biblioteca/estado/${widget.status.name}'),
      counts: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (films > 0) count(false, films),
          if (both) const SizedBox(width: AppSpacing.xs),
          if (shows > 0) count(true, shows),
          if (marked > 0) ...[
            const SizedBox(width: AppSpacing.xs),
            ShelfCount(
              icon: Icons.event_repeat_rounded,
              text: '$marked',
              label: '${l.movieAgain}, $marked',
              accent: SunnyColors.sol,
              selected: again,
              onTap: () => setState(() => _again = !again),
            ),
          ],
          if (widget.status == MovieStatus.viendo && all.length > 1) ...[
            const SizedBox(width: AppSpacing.xs),
            ShelfCount(
              icon: Icons.swap_vert_rounded,
              text: l.priorityAction,
              label: l.priorityTitle,
              accent: SunnyColors.sol,
              onTap: () => _prioritize(context, ref),
            ),
          ],
        ],
      ),
      footer: waiting == null
          ? null
          : ShelfWaiting(
              text: l.shelfWaitingSince(
                waiting.title,
                formatMonth(waiting.addedAt, now: now),
              ),
              accent: SunnyColors.sol,
              onTap: () => openMovie(context, waiting),
            ),
      anchors: widget.anchors,
      anchor: widget.status,
      // Where one moved here goes: its place in this order, if this
      // shelf's filters let it show.
      placeOf: (item) {
        final moved = item as Movie;
        if (only != null && moved.isSeries != only) return null;
        if (again && !moved.again) return null;
        final order = movieLibraryOrder(
          ref.read(movieQueryProvider).copyWith(status: null),
          [
            for (final m in movies)
              if (m.id != moved.id) m,
            moved,
          ],
          ref.read(sunnyWatchingOrderProvider),
        );
        final i = order.indexWhere((m) => m.id == moved.id);
        return i < 0 ? null : i;
      },
      rowKey: (only, again),
      itemKey: (i) => movies[i].id,
      itemCount: movies.length,
      tileHeight: _LibraryTile.heightFor,
      posterHeight: (w) => w * 3 / 2,
      itemBuilder: (context, i, width) => _tile(movies[i], width),
    );
  }
}

/// "Para esta noche" in Sunny: the series under way, then what fits the
/// time left, the genre most seen and the longest kept.
class _Tonight extends ConsumerWidget {
  const _Tonight({required this.movies, required this.topGenre});
  final List<Movie> movies;
  final String? topGenre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Picked anew each hour: the night shortens what fits.
    ref.watchLive(hourTurnProvider);
    final now = ref.watch(clockProvider)();
    final picks = tonightMovies(
      movies,
      now,
      notYet: ref.watchLive(notOutYetProvider) ?? const {},
      topGenre: topGenre,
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
        accent: SunnyColors.sol,
        entries: [
          for (final p in picks)
            TonightEntry(
              cover: MoviePoster(
                url: p.item.posterUrl,
                title: p.item.title,
                width: TonightCard.coverWidth,
              ),
              title: p.item.title,
              icon: movieTonightReason(l, p, now).icon,
              reason: movieTonightReason(l, p, now).text,
              onTap: () => openMovie(context, p.item),
            ),
        ],
      ),
    );
  }
}

/// Why a pick was picked, as its icon and its line: "Sigue con el cap. 6".
({IconData icon, String text}) movieTonightReason(
  AppLocalizations l,
  TonightPick<Movie> p,
  DateTime now,
) {
  String time(int? minutes) =>
      minutes == null ? '' : formatRuntimeShort(l, minutes);
  return switch (p.why) {
    TonightWhy.nextEpisode => (
      icon: Icons.play_circle_rounded,
      text: l.tonightNextEpisode(p.n ?? 1),
    ),
    TonightWhy.startSeries => (
      icon: Icons.live_tv_rounded,
      text: l.tonightStart(time(p.minutes)),
    ),
    TonightWhy.fits => (
      icon: Icons.schedule_rounded,
      text: l.tonightFits(time(p.minutes)),
    ),
    TonightWhy.genre => (
      icon: Icons.theaters_rounded,
      text: l.tonightGenre(movieGenreName(l, p.genre ?? '')),
    ),
    TonightWhy.waiting => (
      icon: Icons.hourglass_bottom_rounded,
      text: l.tonightWaiting(formatMonth(p.since ?? now, now: now)),
    ),
    TonightWhy.again => (
      icon: Icons.event_repeat_rounded,
      text: l.tonightAgain,
    ),
    _ => (icon: Icons.schedule_rounded, text: time(p.minutes)),
  };
}

/// Its page.
void openMovie(BuildContext context, Movie m) =>
    context.push('/pelicula/${Uri.encodeComponent(m.id)}');

/// A status's whole shelf, from its "Ver todo": the statuses as pills on
/// top to move between them, the filters in the corner, and every cover in
/// rows of three.
class MovieShelfScreen extends ConsumerStatefulWidget {
  const MovieShelfScreen({super.key, required this.status});
  final MovieStatus status;

  @override
  ConsumerState<MovieShelfScreen> createState() => _MovieShelfScreenState();
}

class _MovieShelfScreenState extends ConsumerState<MovieShelfScreen> {
  late var _status = widget.status;
  final _arrival = ArrivalWindow();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    // Sunny's own: back in Tsuki, the library is its own again.
    if (ref.watch(ambienteProvider) != Ambiente.sunny) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.canPop()) context.pop();
      });
      return const SizedBox.shrink();
    }
    final all = ref.watch(moviesProvider).value ?? const <Movie>[];
    final query = ref.watch(movieQueryProvider);
    // The filters hold here too; the field's words stay with the library.
    final kept = movieLibraryOrder(
      query.copyWith(status: null, search: ''),
      all,
      ref.watch(sunnyWatchingOrderProvider),
    );
    // One pass: this status' titles, and how many each status has.
    final shown = <Movie>[];
    final counts = <MovieStatus, int>{};
    for (final m in kept) {
      counts[m.status] = (counts[m.status] ?? 0) + 1;
      if (m.status == _status) shown.add(m);
    }
    int count(MovieStatus s) => counts[s] ?? 0;
    final (:genres, :series, eras: _, again: _) = ref.watch(movieKindsProvider);
    final on = query.narrowing + (query.sort != MovieSort.recientes ? 1 : 0);
    return TabTopPage(
      title: shelfTitle(l, _status),
      actions: [
        SizedBox.square(
          dimension: 48,
          child: FilterSquare(
            count: on,
            accent: SunnyColors.sol,
            onTap: () => showRefineSheet(
              context,
              _LibraryRefineSheet(
                genres: [
                  for (final g in MovieGenres.all)
                    if (genres.contains(g)) g,
                ],
                kinds: series > 0 && series < all.length,
                layout: false,
                shelf: _status,
              ),
            ),
          ),
        ),
      ],
      child: CustomScrollView(
        slivers: [
          // The statuses, to move between them here.
          SliverToBoxAdapter(
            child: ShelfPills(
              top: TabTopPage.topOf(context),
              pills: [
                for (final st in MovieStatus.forSeries)
                  if (count(st) > 0 || st == _status)
                    GlassChip(
                      label: shelfTitle(l, st),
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
            ..._grid(context, shown, _arrival, showStatus: false),
        ],
      ),
    );
  }
}

String librarySortName(AppLocalizations l, MovieSort s) => switch (s) {
  MovieSort.recientes => l.movieSortRecent,
  MovieSort.titulo => l.movieSortTitle,
  MovieSort.anio => l.movieSortYear,
  MovieSort.nota => l.movieSortRating,
  MovieSort.corto => l.sortShortest,
};

class _LibraryTile extends ConsumerWidget {
  const _LibraryTile({
    required this.movie,
    required this.showStatus,
    this.flyTo,
  });
  final Movie movie;

  /// Its status in the corner: only where covers of several statuses mix.
  final bool showStatus;

  /// Where a status's shelf takes it, for the cover to fly there when it's
  /// moved; null where there are no shelves (it melts into the status).
  final Rect? Function(MovieStatus status, Movie moved)? flyTo;

  static final _meta = AppColors.luna.withValues(alpha: 0.85);

  /// Its height at [width]: the poster and its one line under it.
  static double heightFor(BuildContext context, double width) =>
      width * 3 / 2 +
      AppSpacing.sm +
      MediaQuery.textScalerOf(context).scale(AppFontSize.caption) * 1.5 +
      4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final facts = movieFacts(l, movie);
    final midway = switch (movie.seriesProgress) {
      final p? => p > 0 && p < 1,
      null => false,
    };
    return Semantics(
      button: true,
      label: [
        movie.title,
        movie.isSeries ? l.movieSeriesBadge : l.movieMovieBadge,
        if (facts.isNotEmpty) facts,
        movie.status.label(l),
        if (movie.again) l.movieAgain,
      ].join(', '),
      excludeSemantics: true,
      child: ArcHold(
        aspect: 2 / 3,
        onOpen: (from, finger) => _movieArc(
          context,
          ref,
          movie,
          from,
          finger,
          cover: MoviePoster(
            url: movie.posterUrl,
            title: movie.title,
            width: from.width,
          ),
          flyTo: flyTo,
        ),
        child: Pressable(
          radius: AppRadius.chip,
          onTap: () => openMovie(context, movie),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      // Every cover alike, whatever its status.
                      LandingGlow(
                        tag: 'poster:${movie.id}',
                        color: SunnyColors.sol,
                        round: 0.08,
                        child: Hero(
                          tag: 'poster:${movie.id}',
                          flightShuttleBuilder: flyFromBelow,
                          child: MoviePoster(
                            url: movie.posterUrl,
                            title: movie.title,
                            width: c.maxWidth,
                            glow: 0.12,
                          ),
                        ),
                      ),
                      if (showStatus)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: MovieStatusDot(status: movie.status),
                        ),
                      if (movie.seriesProgress case final p? when midway)
                        Positioned(
                          left: 6,
                          right: 6,
                          bottom: 6,
                          child: GlowProgress(
                            value: p,
                            color: SunnyColors.sol,
                            height: 3,
                          ),
                        ),
                      // How many times, and whether there's one more to come.
                      if (movie.viewings.length > 1 || movie.again)
                        Positioned(
                          left: 6,
                          // Over how far it is, for a series seen again.
                          bottom: midway ? 15 : 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: SunnyColors.ocaso.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 3,
                              children: [
                                if (movie.again)
                                  const Icon(
                                    Icons.event_repeat_rounded,
                                    size: 14,
                                    color: SunnyColors.sol,
                                  ),
                                if (movie.viewings.length > 1)
                                  Text(
                                    '×${movie.viewings.length}',
                                    style: AppFonts.ui(
                                      size: AppFontSize.caption,
                                      weight: FontWeight.w700,
                                      color: SunnyColors.sol,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Only the poster speaks for it; under it, what it is, its year
              // and how long it lasts (a series: its seasons).
              // Whole on any phone: on a narrow one it shrinks a little
              // rather than cut "2h 35m" short.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KindMark(series: movie.isSeries, color: _meta, size: 14),
                    if (facts.isNotEmpty) ...[
                      const SizedBox(width: 5),
                      Text(
                        facts,
                        maxLines: 1,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          weight: FontWeight.w600,
                          color: _meta,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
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
      text: filtered ? context.l.movieNoneShown : context.l.nothingHere,
      onClear: filtered
          ? ref.read(movieQueryProvider.notifier).clearFilters
          : null,
      onSearch: search.isEmpty
          ? null
          : () {
              ref.read(movieSearchTextProvider.notifier).lookFor(search);
              context.go('/buscar');
            },
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        navBarClearance(context),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.local_movies_rounded,
            size: 44,
            color: SunnyColors.sol,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l.movieLibraryEmpty,
            textAlign: TextAlign.center,
            style: AppFonts.display(size: AppFontSize.headline),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.movieLibraryEmptyBody,
            textAlign: TextAlign.center,
            style: AppFonts.ui(color: AppColors.lunaDim, height: 1.4),
          ),
          const SizedBox(height: AppSpacing.xl),
          SunButton(
            label: l.movieGoSearch,
            icon: Icons.travel_explore_rounded,
            onPressed: () => context.go('/buscar'),
          ),
        ],
      ),
    );
  }
}
