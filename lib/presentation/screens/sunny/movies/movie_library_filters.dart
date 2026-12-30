import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_query.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../state/search_page_providers.dart'
    show movieLibraryGenresProvider;
import '../../../widgets/search/pick_grid.dart';
import '../../../widgets/search/refine.dart';
import '../../../widgets/sky/sun_orbits.dart' show orbitHue;
import '../../library/library_filters.dart' show LayoutChoices;
import 'movie_filters_bar.dart' show movieEraName;
import 'movie_visuals.dart';

const _accent = SunnyColors.sol;

MovieQueryNotifier _filters(WidgetRef ref) =>
    ref.read(movieQueryProvider.notifier);

/// Sunny's library filters at once, as the ones in Buscar: films or series,
/// the genres and the years as cards, how long and the order. Each tap
/// filters what's behind at once; no button to apply.
///
/// Each section follows only its own filter: a tap redraws the card it
/// changes, not the sheet.
class MovieLibraryRefineSheet extends ConsumerWidget {
  const MovieLibraryRefineSheet({super.key, this.layout = false, this.shelf});

  /// The one shelf behind the sheet; none, the whole library.
  final MovieStatus? shelf;

  /// All together (not by shelves): posters or spines is a choice.
  final bool layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(movieQueryProvider);
    final all = ref.watch(moviesProvider).value ?? const <Movie>[];
    final kinds = ref.watch(movieKindsProvider);
    // What's behind the sheet, counted as it's shown there.
    final behind = shelf != null
        ? query.copyWith(status: shelf, search: '')
        : layout
        ? query
        : query.copyWith(status: null);
    return RefineSheet(
      canClear: query.narrowing > 0 || query.sort != MovieSort.recientes,
      onClear: _filters(ref).clearNarrowing,
      found: context.l.foundTitles(behind.apply(all).length),
      sections: [
        // Films and series both kept: which to show is a choice.
        if (query.series != null ||
            (kinds.series > 0 && kinds.series < all.length))
          const _KindSection(),
        if (kinds.genres.isNotEmpty || query.genres.isNotEmpty)
          const _GenreSection(),
        // All from the same years: no choice to make.
        if (kinds.eras.length > 1 || query.era != null) const _EraSection(),
        const _LengthSection(),
        const _SortSection(),
        // Only with something marked (or with the filter still on).
        if (query.again || kinds.again > 0) const _AgainSection(),
        if (layout) const _LayoutSection(),
      ],
    );
  }
}

/// Films or series: neither picked, both show.
class _KindSection extends ConsumerWidget {
  const _KindSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final only = ref.watch(movieQueryProvider.select((q) => q.series));
    return PickGrid(
      title: l.filterKind,
      icon: Icons.local_movies_rounded,
      accent: _accent,
      picks: [
        for (final (series, label, icon, color) in [
          (false, l.movieKindMovies, Icons.movie_rounded, SunnyColors.sol),
          (true, l.movieKindSeries, Icons.live_tv_rounded, SunnyColors.alba),
        ])
          Pick(
            label: label,
            icon: icon,
            color: color,
            selected: only == series,
            onTap: () => _filters(ref).setSeries(
              ref.read(movieQueryProvider).series == series ? null : series,
            ),
          ),
      ],
    );
  }
}

/// Each genre in the color of its orbit, the ones kept the most first.
class _GenreSection extends ConsumerWidget {
  const _GenreSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final picked = ref.watch(movieQueryProvider.select((q) => q.genres));
    return PickGrid(
      title: l.filterGenre,
      icon: Icons.theaters_rounded,
      accent: _accent,
      picks: [
        for (final g in ref.watch(movieLibraryGenresProvider))
          Pick(
            label: movieGenreName(l, g),
            icon: movieGenreIcon(g),
            color: orbitHue(g),
            selected: picked.contains(g),
            onTap: () => _filters(ref).toggleGenre(g),
          ),
      ],
    );
  }
}

class _EraSection extends ConsumerWidget {
  const _EraSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final kept = ref.watch(movieKindsProvider.select((k) => k.eras));
    final era = ref.watch(movieQueryProvider.select((q) => q.era));
    return PickGrid(
      title: l.filterEra,
      icon: Icons.history_toggle_off_rounded,
      accent: _accent,
      picks: [
        for (final (i, e) in MovieQuery.eras.indexed)
          if (kept.contains(e) || era == e)
            Pick(
              label: movieEraName(l, e),
              // From the newest to the oldest, one light into the other.
              color: Color.lerp(
                SunnyColors.sol,
                SunnyColors.alba,
                i / (MovieQuery.eras.length - 1),
              )!,
              selected: era == e,
              onTap: () => _filters(ref).toggleEra(e),
            ),
      ],
    );
  }
}

class _LengthSection extends ConsumerWidget {
  const _LengthSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final most = ref.watch(movieQueryProvider.select((q) => q.maxMinutes));
    return RefineSection(
      title: l.filterLength,
      icon: Icons.hourglass_bottom_rounded,
      accent: _accent,
      child: RefineChoices(
        children: [
          for (final m in MovieQuery.lengths)
            RefineChip(
              label: l.filterUpTo(formatRuntimeShort(l, m)),
              accent: _accent,
              selected: most == m,
              onTap: () => _filters(ref).toggleMaxMinutes(m),
            ),
        ],
      ),
    );
  }
}

class _SortSection extends ConsumerWidget {
  const _SortSection();

  static IconData _icon(MovieSort s) => switch (s) {
    MovieSort.recientes => Icons.history_rounded,
    MovieSort.titulo => Icons.sort_by_alpha_rounded,
    MovieSort.anio => Icons.calendar_month_rounded,
    MovieSort.nota => Icons.wb_sunny_rounded,
    MovieSort.corto => Icons.hourglass_bottom_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final sort = ref.watch(movieQueryProvider.select((q) => q.sort));
    return RefineSection(
      title: l.filterSort,
      icon: Icons.sort_rounded,
      accent: _accent,
      child: RefineChoices(
        children: [
          for (final s in MovieSort.values)
            RefineChip(
              label: librarySortName(l, s),
              icon: _icon(s),
              accent: _accent,
              selected: sort == s,
              onTap: () => _filters(ref).setSort(s),
            ),
        ],
      ),
    );
  }
}

class _AgainSection extends ConsumerWidget {
  const _AgainSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return PickGrid(
      title: l.movieShelfVistas,
      icon: Icons.wb_sunny_rounded,
      accent: _accent,
      picks: [
        Pick(
          label: l.movieAgain,
          icon: Icons.event_repeat_rounded,
          color: MovieStatus.vista.color,
          selected: ref.watch(movieQueryProvider.select((q) => q.again)),
          onTap: () =>
              _filters(ref).setAgain(!ref.read(movieQueryProvider).again),
        ),
      ],
    );
  }
}

class _LayoutSection extends ConsumerWidget {
  const _LayoutSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final spines = ref.watch(librarySpinesProvider);
    return LayoutChoices(
      accent: _accent,
      grouped: ref.watch(sunnyGroupedProvider),
      onGroup: (on) => setSunnyGrouped(ref, on),
      choices: [
        RefineChip(
          label: l.libraryLayoutCovers,
          icon: Icons.grid_view_rounded,
          accent: _accent,
          selected: !spines,
          onTap: () => setLibrarySpines(ref, false),
        ),
        RefineChip(
          label: l.libraryLayoutSpines,
          icon: Icons.view_week_rounded,
          accent: _accent,
          selected: spines,
          onTap: () => setLibrarySpines(ref, true),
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
  MovieSort.corto => l.sortShortest,
};
