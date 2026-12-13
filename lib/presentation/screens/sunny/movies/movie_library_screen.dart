import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../widgets/glow.dart';
import '../../../widgets/arrive.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_query.dart';
import '../../../../domain/sunny/movie_result.dart' show MovieGenres;
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../state/movie_providers.dart';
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
    final shown = ref.watch(shownMoviesProvider);
    final stats = ref.watch(movieStatsProvider);
    final query = ref.watch(movieQueryProvider);
    final top = MediaQuery.paddingOf(context).top;
    final empty = loaded && all.isEmpty;
    final genres = {for (final m in all) ...m.genres};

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
                    GlassIconButton(
                      icon: Icons.add_rounded,
                      tooltip: l.movieAddTitle,
                      color: SunnyColors.sol,
                      onTap: () => context.go('/buscar'),
                    ),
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
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              navBarClearance(context),
            ),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context);
                final tile =
                    (constraints.crossAxisExtent - 2 * AppSpacing.md) / 3;
                final extent =
                    tile * 3 / 2 +
                    AppSpacing.sm +
                    scale.scale(AppFontSize.caption) * 1.5 +
                    4;
                return SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: AppSpacing.lg,
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisExtent: extent,
                  ),
                  itemCount: shown.length,
                  itemBuilder: (context, i) => Arrive(
                    key: ValueKey(shown[i].id),
                    play: _arrival.open(),
                    delay: Duration(milliseconds: i.clamp(0, 12) * 30),
                    child: _LibraryTile(movie: shown[i]),
                  ),
                );
              },
            ),
          ),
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
    required this.all,
    required this.query,
    required this.genres,
    required this.field,
  });

  final List<Movie> all;
  final MovieQuery query;
  final Set<String> genres;
  final Widget field;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final notifier = ref.read(movieQueryProvider.notifier);
    int count(MovieStatus s) => all.where((m) => m.status == s).length;
    final orderedGenres = [
      for (final g in MovieGenres.all)
        if (genres.contains(g)) g,
    ];
    final series = all.where((m) => m.isSeries).length;
    void open() =>
        showRefineSheet(context, _LibraryRefineSheet(genres: orderedGenres));
    final active = <ActiveFilter>[
      if (query.genre case final g?)
        ActiveFilter(
          label: movieGenreName(l, g),
          icon: Icons.theaters_rounded,
          onRemove: () => notifier.setGenre(null),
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
                if (series > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  KindSwitch<bool?>(
                    accent: SunnyColors.sol,
                    value: query.series,
                    onChanged: notifier.setSeries,
                    items: [
                      KindItem(
                        null,
                        l.movieKindAll,
                        Icons.auto_awesome_mosaic_rounded,
                      ),
                      KindItem(false, l.movieKindMovies, Icons.movie_rounded),
                      KindItem(true, l.movieKindSeries, Icons.live_tv_rounded),
                    ],
                  ),
                ],
                if (active.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: RefineBar(
                      withButton: false,
                      accent: SunnyColors.sol,
                      hint: l.filtersTitle,
                      onOpen: open,
                      onClear: () {
                        notifier.setGenre(null);
                        notifier.setSort(MovieSort.recientes);
                      },
                      active: active,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              children: [
                GlassChip(
                  label: l.movieFilterAll,
                  selected: query.status == null,
                  color: SunnyColors.sol,
                  count: all.length,
                  onTap: () => notifier.setStatus(null),
                ),
                // Por ver, Viendo (when there are series), Vista, Abandonada.
                for (final s in MovieStatus.forSeries)
                  if (s != MovieStatus.viendo || count(s) > 0 || series > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: GlassChip(
                        label: s.label(l),
                        icon: s.icon,
                        color: s.color,
                        count: count(s),
                        selected: query.status == s,
                        onTap: () =>
                            notifier.setStatus(query.status == s ? null : s),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The library's filters at once: the order and the genre. Each tap
/// applies; the grid behind follows.
class _LibraryRefineSheet extends ConsumerWidget {
  const _LibraryRefineSheet({required this.genres});

  /// The genres the library has, in their usual order.
  final List<String> genres;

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
    return RefineSheet(
      canClear: query.genre != null || query.sort != MovieSort.recientes,
      onClear: () {
        notifier.setGenre(null);
        notifier.setSort(MovieSort.recientes);
      },
      done: SunButton(
        label: l.filtersShow,
        icon: Icons.check_rounded,
        onPressed: () => Navigator.pop(context),
      ),
      sections: [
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
            child: RefineChoices(
              children: [
                for (final g in genres)
                  RefineChip(
                    label: movieGenreName(l, g),
                    accent: accent,
                    selected: query.genre == g,
                    onTap: () => notifier.setGenre(query.genre == g ? null : g),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String librarySortName(AppLocalizations l, MovieSort s) => switch (s) {
  MovieSort.recientes => l.movieSortRecent,
  MovieSort.titulo => l.movieSortTitle,
  MovieSort.anio => l.movieSortYear,
  MovieSort.nota => l.movieSortRating,
};

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({required this.movie});
  final Movie movie;

  static final _meta = AppColors.luna.withValues(alpha: 0.85);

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
