import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import 'movie_sheets.dart';
import 'movie_visuals.dart';

/// Biblioteca in Sunny: the Controller's cinema.
class MovieLibraryScreen extends ConsumerStatefulWidget {
  const MovieLibraryScreen({super.key});

  @override
  ConsumerState<MovieLibraryScreen> createState() => _MovieLibraryScreenState();
}

class _MovieLibraryScreenState extends ConsumerState<MovieLibraryScreen> {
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
                    if (!empty) _SortButton(sort: query.sort),
                    const SizedBox(width: AppSpacing.sm),
                    GlassIconButton(
                      icon: Icons.add_rounded,
                      tooltip: l.movieAddTitle,
                      color: SunnyColors.sol,
                      onTap: () => showAddMovieSheet(context),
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
                  const SizedBox(height: AppSpacing.lg),
                  GlassTextField(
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
                              ref
                                  .read(movieQueryProvider.notifier)
                                  .setSearch('');
                            },
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!empty) ...[
          const SliverToBoxAdapter(child: EstrenosSection()),
          SliverToBoxAdapter(
            child: _Filters(all: all, query: query, genres: genres),
          ),
        ],
        if (!loaded)
          const SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(color: SunnyColors.sol),
            ),
          )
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
                    scale.scale(AppFontSize.body) * 1.2 * 2 +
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
                  itemBuilder: (context, i) =>
                      _LibraryTile(movie: shown[i], key: ValueKey(shown[i].id))
                          .animate(delay: (i.clamp(0, 12) * 30).ms)
                          .fadeIn(duration: AppMotion.normal),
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
          Text(
            value,
            style: AppFonts.display(size: AppFontSize.headline).copyWith(
              color: color,
              shadows: [
                Shadow(color: color.withValues(alpha: 0.5), blurRadius: 16),
              ],
            ),
          ),
          Text(label, style: AppFonts.label()),
        ],
      ),
    );
    return GlassCard(
      tint: SunnyColors.sol,
      glow: 0.3,
      onTap: () => context.push('/cine'),
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.sm,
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
          if (stats.topGenre != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l.movieTopGenre(movieGenreName(l, stats.topGenre!)),
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          IconLabel(
            l.cineStatsOpen,
            icon: Icons.arrow_forward_rounded,
            color: SunnyColors.sol,
            size: AppFontSize.caption,
          ),
        ],
      ),
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters({
    required this.all,
    required this.query,
    required this.genres,
  });

  final List<Movie> all;
  final MovieQuery query;
  final Set<String> genres;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final notifier = ref.read(movieQueryProvider.notifier);
    int count(MovieStatus s) => all.where((m) => m.status == s).length;
    final orderedGenres = [
      for (final g in MovieGenres.all)
        if (genres.contains(g)) g,
    ];
    Widget row(List<Widget> chips) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          for (final c in chips) ...[c, const SizedBox(width: AppSpacing.sm)],
        ],
      ),
    );
    final series = all.where((m) => m.isSeries).length;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        children: [
          if (series > 0) ...[
            row([
              for (final (kind, label) in [
                (null, l.movieKindAll),
                (false, l.movieKindMovies),
                (true, l.movieKindSeries),
              ])
                GlassChip(
                  label: label,
                  icon: kind == null
                      ? null
                      : kind
                      ? Icons.live_tv_rounded
                      : Icons.local_movies_rounded,
                  color: SunnyColors.alba,
                  count: kind == null
                      ? null
                      : kind
                      ? series
                      : all.length - series,
                  selected: query.series == kind,
                  onTap: () => notifier.setSeries(kind),
                ),
            ]),
            const SizedBox(height: AppSpacing.sm),
          ],
          row([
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
                GlassChip(
                  label: s.label(l),
                  icon: s.icon,
                  color: s.color,
                  count: count(s),
                  selected: query.status == s,
                  onTap: () => notifier.setStatus(query.status == s ? null : s),
                ),
          ]),
          if (orderedGenres.length > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            row([
              GlassChip(
                label: l.movieAllGenres,
                selected: query.genre == null,
                color: SunnyColors.corazon,
                onTap: () => notifier.setGenre(null),
              ),
              for (final g in orderedGenres)
                GlassChip(
                  label: movieGenreName(l, g),
                  selected: query.genre == g,
                  color: SunnyColors.corazon,
                  onTap: () => notifier.setGenre(query.genre == g ? null : g),
                ),
            ]),
          ],
        ],
      ),
    );
  }
}

class _SortButton extends ConsumerWidget {
  const _SortButton({required this.sort});
  final MovieSort sort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    String name(MovieSort s) => switch (s) {
      MovieSort.recientes => l.movieSortRecent,
      MovieSort.titulo => l.movieSortTitle,
      MovieSort.anio => l.movieSortYear,
      MovieSort.nota => l.movieSortRating,
    };
    return PopupMenuButton<MovieSort>(
      tooltip: l.movieSort,
      initialValue: sort,
      color: SunnyColors.penumbra,
      onSelected: ref.read(movieQueryProvider.notifier).setSort,
      itemBuilder: (_) => [
        for (final s in MovieSort.values)
          PopupMenuItem(
            value: s,
            child: Text(
              name(s),
              style: AppFonts.ui(
                color: s == sort ? SunnyColors.sol : AppColors.luna,
                weight: s == sort ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
      ],
      child: const IgnorePointer(
        child: GlassIconButton(
          icon: Icons.sort_rounded,
          color: AppColors.lunaDim,
          onTap: _noop,
        ),
      ),
    );
  }
}

void _noop() {}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({super.key, required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Semantics(
      button: true,
      label: [
        movie.title,
        if (movie.year != null) '${movie.year}',
        movie.status.label(l),
        if (movie.rating != null) '${movie.rating}/5',
      ].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => context.push('/pelicula/${Uri.encodeComponent(movie.id)}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: LayoutBuilder(
                builder: (context, c) => Stack(
                  children: [
                    Opacity(
                      opacity: movie.status == MovieStatus.abandonada
                          ? 0.55
                          : 1,
                      child: Hero(
                        tag: 'poster:${movie.id}',
                        child: MoviePoster(
                          url: movie.posterUrl,
                          title: movie.title,
                          width: c.maxWidth,
                          glow: movie.status.isSeen ? 0.3 : 0.12,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: MovieStatusDot(status: movie.status),
                    ),
                    if (movie.isSeries)
                      const Positioned(top: 6, left: 6, child: SeriesBadge()),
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
            Text(
              movie.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.ui(
                size: AppFontSize.body,
                weight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            Row(
              children: [
                if (movie.year != null)
                  Text(
                    '${movie.year}',
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaFaint,
                    ),
                  ),
                if (movie.year != null && movie.rating != null)
                  const SizedBox(width: AppSpacing.sm),
                if (movie.rating != null)
                  SunRow(rating: movie.rating!, size: 11),
              ],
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
