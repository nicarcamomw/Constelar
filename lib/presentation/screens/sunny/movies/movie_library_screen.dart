import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../widgets/glow.dart';
import '../../../widgets/arrive.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/ambient_palette.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_query.dart';
import '../../../../domain/sunny/movie_result.dart' show MovieGenres;
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../state/ambiente_providers.dart';
import '../../../state/movie_providers.dart';
import '../../../../domain/ambiente/ambiente.dart';
import '../../../widgets/glass/glass.dart';
import '../../../widgets/estrenos/estrenos_section.dart';
import '../../../widgets/glass/glass_controls.dart';
import 'movie_grid.dart' show PosterSkeleton;
import 'movie_visuals.dart';
import '../../../widgets/search/refine.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/hero_flight.dart';

/// Biblioteca in Sunny: the Controller's cinema.
class MovieLibraryScreen extends ConsumerStatefulWidget {
  const MovieLibraryScreen({super.key});

  @override
  ConsumerState<MovieLibraryScreen> createState() => _MovieLibraryScreenState();
}

class _MovieLibraryScreenState extends ConsumerState<MovieLibraryScreen> {
  final _arrival = ArrivalWindow();
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(movieQueryProvider).search);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final loaded = ref.watch(moviesProvider).hasValue;
    final all = ref.watch(moviesProvider).value ?? const <Movie>[];
    final stats = ref.watch(movieStatsProvider);
    final query = ref.watch(movieQueryProvider);
    final top = MediaQuery.paddingOf(context).top;
    final empty = loaded && all.isEmpty;
    final genres = {for (final m in all) ...m.genres};
    final shelves = ref.watch(libraryShelvesProvider);
    // By shelves every status at once (each picked inside its own); as a
    // grid, the status its pills pick.
    final shown = (shelves ? query.copyWith(status: null) : query).apply(all);
    final searching = query.search.trim().isNotEmpty;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        // Who she is: the title, what lights Sunny and the numbers.
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top + AppSpacing.lg,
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
                    // By shelves or as one grid: how the library is laid out.
                    if (!empty) _ViewSquare(shelves: shelves),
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
            child: Center(
              child: Text(
                l.movieNoneShown,
                style: AppFonts.ui(color: AppColors.lunaFaint),
              ),
            ),
          )
        // As a grid, or words in the field: one grid of what's shown.
        else if (searching || !shelves)
          ..._grid(
            context,
            shown,
            _arrival,
            // Its status in the corner only where statuses mix.
            showStatus: searching || query.status == null,
          )
        else ...[
          for (final st in MovieStatus.forSeries)
            if (shown.where((m) => m.status == st).toList() case final list
                when list.isNotEmpty)
              SliverToBoxAdapter(
                child: _Shelf(status: st, movies: list),
              ),
          SliverToBoxAdapter(child: SizedBox(height: navBarClearance(context))),
        ],
      ],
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
              cell('${stats.toSee}', l.movieStatToSee, SunnyColors.alba),
              cell(
                (stats.minutes / 60).toStringAsFixed(
                  stats.minutes < 600 ? 1 : 0,
                ),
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
                IconLabel(
                  l.cineStatsOpen,
                  icon: Icons.arrow_forward_rounded,
                  color: SunnyColors.sol,
                  size: AppFontSize.caption,
                ),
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
      _LibraryRefineSheet(genres: orderedGenres, kinds: mixed),
    );
    final active = <ActiveFilter>[
      if (query.series case final only?)
        ActiveFilter(
          label: only ? l.movieKindSeries : l.movieKindMovies,
          icon: only ? Icons.live_tv_rounded : Icons.movie_rounded,
          onRemove: () => notifier.setSeries(null),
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
                if (active.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: RefineBar(
                      withButton: false,
                      accent: SunnyColors.sol,
                      hint: l.filtersTitle,
                      onOpen: open,
                      onClear: () {
                        notifier.setSeries(null);
                        notifier.clearGenres();
                        notifier.setSort(MovieSort.recientes);
                      },
                      active: active,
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
              child: _StatusStrip(
                selected: query.status,
                onSelect: notifier.setStatus,
                items: [
                  (
                    status: null,
                    label: l.movieFilterAll,
                    icon: Icons.grid_view_rounded,
                    color: SunnyColors.sol,
                    count: all.length,
                  ),
                  // Por ver, Viendo (when there are series), Vista, Abandonada.
                  for (final s in MovieStatus.forSeries)
                    if (s != MovieStatus.viendo || count(s) > 0 || series > 0)
                      (
                        status: s,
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

typedef _StatusItem = ({
  MovieStatus? status,
  String label,
  IconData icon,
  Color color,
  int count,
});

/// The statuses side by side, filling the row: the chosen one wide enough
/// for its name, the rest their icon and count. Choosing another slides the
/// room over to it. A chosen one touched again goes back to all.
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<_StatusItem> items;
  final MovieStatus? selected;
  final ValueChanged<MovieStatus?> onSelect;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final n = items.length;
      final room = c.maxWidth - _gap * (n - 1);
      final wide = room * (n > 4 ? 0.38 : 0.42);
      final narrow = (room - wide) / (n - 1);
      return SizedBox(
        height: 38,
        child: Row(
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              _StatusPill(
                item: items[i],
                width: items[i].status == selected ? wide : narrow,
                selected: items[i].status == selected,
                onTap: () {
                  final s = items[i].status;
                  onSelect(s == selected ? null : s);
                },
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.item,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  final _StatusItem item;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    final color = item.color;
    final count = Text(
      '${item.count}',
      style: AppFonts.ui(
        size: AppFontSize.caption,
        weight: FontWeight.w600,
        color: selected ? color : AppColors.lunaFaint,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '${item.label}, ${item.count}',
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.pill,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.normal,
          curve: AppMotion.move,
          width: width,
          height: 38,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? [
                      color.withValues(alpha: 0.30),
                      color.withValues(alpha: 0.10),
                    ]
                  : [palette.glassFillTop, palette.glassFillBottom],
            ),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.7)
                  : palette.rimBright.withValues(alpha: 0.3),
            ),
          ),
          // Shrinks rather than spills while the room moves between pills.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.icon,
                  size: 15,
                  // Without its name, its color says which it is.
                  color: selected ? color : color.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 5),
                if (selected) ...[
                  Text(
                    item.label,
                    style: AppFonts.ui(
                      size: AppFontSize.body,
                      weight: FontWeight.w600,
                      color: AppColors.luna,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                count,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The library's filters at once: films or series, the order and the
/// genres. Each tap filters the grid behind at once; no button to apply.
class _LibraryRefineSheet extends ConsumerWidget {
  const _LibraryRefineSheet({required this.genres, required this.kinds});

  /// The genres the library has, in their usual order.
  final List<String> genres;

  /// Both films and series are kept: the choice between them shows.
  final bool kinds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final query = ref.watch(movieQueryProvider);
    final notifier = ref.read(movieQueryProvider.notifier);
    const accent = SunnyColors.sol;
    IconData sortIcon(MovieSort s) => switch (s) {
      MovieSort.recientes => Icons.history_rounded,
      MovieSort.titulo => Icons.sort_by_alpha_rounded,
      MovieSort.anio => Icons.calendar_month_rounded,
      MovieSort.nota => Icons.wb_sunny_rounded,
    };
    // Both ticked shows both; one of them can't be left with neither.
    final films = query.series != true, shows = query.series != false;
    return RefineSheet(
      canClear:
          query.series != null ||
          query.genres.isNotEmpty ||
          query.sort != MovieSort.recientes,
      onClear: () {
        notifier.setSeries(null);
        notifier.clearGenres();
        notifier.setSort(MovieSort.recientes);
      },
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
}) => [
  SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.md,
      AppSpacing.page,
      navBarClearance(context),
    ),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) {
        final tile = (constraints.crossAxisExtent - 2 * AppSpacing.sm) / 3;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AppSpacing.lg,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisExtent: _LibraryTile.heightFor(context, tile),
          ),
          itemCount: movies.length,
          itemBuilder: (context, i) => Arrive(
            key: ValueKey(movies[i].id),
            play: arrival.open(),
            delay: Duration(milliseconds: i.clamp(0, 12) * 30),
            child: _LibraryTile(movie: movies[i], showStatus: showStatus),
          ),
        );
      },
    ),
  ),
];

/// A status as a shelf's title: "Por ver", "Vistas".
String shelfTitle(AppLocalizations l, MovieStatus s) => switch (s) {
  MovieStatus.porVer => l.movieShelfPorVer,
  MovieStatus.viendo => l.movieShelfViendo,
  MovieStatus.vista => l.movieShelfVistas,
  MovieStatus.abandonada => l.movieShelfAbandonadas,
};

/// How many films and series, each with its icon: a clapperboard and 12, a
/// TV and 3.
class _KindCounts extends StatelessWidget {
  const _KindCounts({required this.movies});
  final List<Movie> movies;

  @override
  Widget build(BuildContext context) {
    final shows = movies.where((m) => m.isSeries).length;
    final films = movies.length - shows;
    Widget count(bool series, int n) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KindMark(series: series, color: AppColors.lunaDim, size: 16),
        const SizedBox(width: 4),
        Text(
          '$n',
          style: AppFonts.ui(
            size: AppFontSize.bodyLg,
            weight: FontWeight.w600,
            color: AppColors.lunaDim,
          ),
        ),
      ],
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (films > 0) count(false, films),
        if (films > 0 && shows > 0) const SizedBox(width: AppSpacing.md),
        if (shows > 0) count(true, shows),
      ],
    );
  }
}

/// One status of the library: its name, how many films and series, "Ver
/// todo", and its covers in a row that slides.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.status, required this.movies});

  final MovieStatus status;
  final List<Movie> movies;

  /// The most a shelf lays out; the rest wait behind "Ver todo".
  static const _most = 24;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final width = MediaQuery.sizeOf(context).width;
    // A little under three across: the third is cut at the edge, so it
    // reads as a row that slides.
    final tile = (width - AppSpacing.page) / 2.95 - AppSpacing.md;
    void open() => context.push('/biblioteca/estado/${status.name}');
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              children: [
                // The name and its counts take what's left: "Ver todo" sits
                // against the right edge on every shelf.
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Semantics(
                          header: true,
                          child: Text(
                            shelfTitle(l, status),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.display(
                              size: AppFontSize.headline + 2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      _KindCounts(movies: movies),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: open,
                  style: TextButton.styleFrom(
                    foregroundColor: SunnyColors.sol,
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.only(left: AppSpacing.sm),
                  ),
                  child: Text(
                    l.movieShelfSeeAll,
                    style: AppFonts.ui(
                      size: AppFontSize.body,
                      weight: FontWeight.w600,
                      color: SunnyColors.sol,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: _LibraryTile.heightFor(context, tile),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              itemCount: math.min(movies.length, _most),
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, i) => SizedBox(
                width: tile,
                // The shelf says its status: no need on each cover.
                child: _LibraryTile(movie: movies[i], showStatus: false),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
    final kept = query.copyWith(status: null, search: '').apply(all);
    final shown = [
      for (final m in kept)
        if (m.status == _status) m,
    ];
    int count(MovieStatus s) => kept.where((m) => m.status == s).length;
    final genres = {for (final m in all) ...m.genres};
    final series = all.where((m) => m.isSeries).length;
    final on =
        (query.series != null ? 1 : 0) +
        query.genres.length +
        (query.sort != MovieSort.recientes ? 1 : 0);
    final top = MediaQuery.paddingOf(context).top;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top + AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                GlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: l.back,
                  onTap: () => context.pop(),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      shelfTitle(l, _status),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.display(size: AppFontSize.headline),
                    ),
                  ),
                ),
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
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // The statuses, to move between them here.
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                for (final st in MovieStatus.forSeries)
                  if (count(st) > 0 || st == _status)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: GlassChip(
                        label: shelfTitle(l, st),
                        icon: st.icon,
                        color: st.color,
                        count: count(st),
                        selected: st == _status,
                        onTap: () => setState(() => _status = st),
                      ),
                    ),
              ],
            ),
          ),
        ),
        if (shown.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                l.movieNoneShown,
                style: AppFonts.ui(color: AppColors.lunaFaint),
              ),
            ),
          )
        else
          ..._grid(context, shown, _arrival, showStatus: false),
      ],
    );
  }
}

/// How the library is laid out, as a square in its corner: by shelves (an
/// open book, one page filled) or as one grid (four squares, the last one
/// empty). A tap turns it to the other.
class _ViewSquare extends ConsumerWidget {
  const _ViewSquare({required this.shelves});
  final bool shelves;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    const radius = AppRadius.card - 6;
    const color = SunnyColors.sol;
    return Semantics(
      button: true,
      label: shelves ? l.movieViewShelves : l.movieViewGrid,
      excludeSemantics: true,
      child: Tooltip(
        message: shelves ? l.movieViewShelves : l.movieViewGrid,
        child: Pressable(
          radius: radius,
          color: color,
          onTap: () => setLibraryShelves(ref, !shelves),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.18),
                  color.withValues(alpha: 0.06),
                ],
              ),
              border: Border.all(color: color.withValues(alpha: 0.45)),
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: AppMotion.normal,
              switchInCurve: AppMotion.move,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(
                  scale: Tween(begin: 0.7, end: 1.0).animate(a),
                  child: child,
                ),
              ),
              child: CustomPaint(
                key: ValueKey(shelves),
                size: const Size.square(22),
                painter: shelves
                    ? const _BookGlyph(color)
                    : const _GridGlyph(color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Four rounded squares, the lower right one only its outline.
class _GridGlyph extends CustomPainter {
  const _GridGlyph(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final gap = s * 0.14;
    final cell = (s - gap) / 2;
    final r = Radius.circular(s * 0.09);
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.08;
    for (var k = 0; k < 4; k++) {
      final x = (k % 2) * (cell + gap), y = (k ~/ 2) * (cell + gap);
      final rect = Rect.fromLTWH(x, y, cell, cell);
      if (k == 3) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(line.strokeWidth / 2), r),
          line,
        );
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(rect, r), fill);
      }
    }
  }

  @override
  bool shouldRepaint(_GridGlyph old) => old.color != color;
}

/// An open book seen from the front: the left page filled, the right one
/// its outline, each rising a little toward its outer edge.
class _BookGlyph extends CustomPainter {
  const _BookGlyph(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final w = s * 0.08;
    final cx = s / 2;
    final top = s * 0.14, bottom = s * 0.9, outer = s * 0.04;
    Path page(double edge) => Path()
      ..moveTo(cx, top + s * 0.1)
      ..quadraticBezierTo(cx + (edge - cx) * 0.45, top - s * 0.02, edge, top)
      ..lineTo(edge, bottom - s * 0.1)
      ..quadraticBezierTo(
        cx + (edge - cx) * 0.45,
        bottom - s * 0.12,
        cx,
        bottom,
      )
      ..close();
    canvas.drawPath(page(outer + w / 2), Paint()..color = color);
    canvas.drawPath(
      page(s - outer - w / 2),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_BookGlyph old) => old.color != color;
}

String librarySortName(AppLocalizations l, MovieSort s) => switch (s) {
  MovieSort.recientes => l.movieSortRecent,
  MovieSort.titulo => l.movieSortTitle,
  MovieSort.anio => l.movieSortYear,
  MovieSort.nota => l.movieSortRating,
};

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({required this.movie, required this.showStatus});
  final Movie movie;

  /// Its status in the corner: only where covers of several statuses mix.
  final bool showStatus;

  static final _meta = AppColors.luna.withValues(alpha: 0.85);

  /// Its height at [width]: the poster and its one line under it.
  static double heightFor(BuildContext context, double width) =>
      width * 3 / 2 +
      AppSpacing.sm +
      MediaQuery.textScalerOf(context).scale(AppFontSize.caption) * 1.5 +
      4;

  /// "2023 • 2h 22m", "2008 • 5 temp.": what's known of it.
  String _facts(AppLocalizations l) => [
    if (movie.year != null) '${movie.year}',
    if (movie.isSeries && movie.seasons != null)
      l.movieSeasonsShort(movie.seasons!)
    else if (!movie.isSeries && movie.runtime != null && movie.runtime! > 0)
      formatRuntimeShort(l, movie.runtime!),
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final facts = _facts(l);
    return Semantics(
      button: true,
      label: [
        movie.title,
        movie.isSeries ? l.movieSeriesBadge : l.movieMovieBadge,
        if (facts.isNotEmpty) facts,
        movie.status.label(l),
      ].join(', '),
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: () => context.push('/pelicula/${Uri.encodeComponent(movie.id)}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: LayoutBuilder(
                builder: (context, c) => Stack(
                  children: [
                    Hero(
                      tag: 'poster:${movie.id}',
                      flightShuttleBuilder: flyFromBelow,
                      child: MoviePoster(
                        url: movie.posterUrl,
                        title: movie.title,
                        width: c.maxWidth,
                        glow: movie.status.isSeen ? 0.3 : 0.12,
                        opacity: movie.status == MovieStatus.abandonada
                            ? 0.55
                            : 1,
                      ),
                    ),
                    if (showStatus)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: MovieStatusDot(status: movie.status),
                      ),
                    if (movie.seriesProgress case final p? when p > 0 && p < 1)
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
                    if (movie.viewings.length > 1)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: SunnyColors.ocaso.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '×${movie.viewings.length}',
                            style: AppFonts.ui(
                              size: AppFontSize.caption,
                              weight: FontWeight.w700,
                              color: SunnyColors.sol,
                            ),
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
    );
  }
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
