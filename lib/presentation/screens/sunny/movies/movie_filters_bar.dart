import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie_filters.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../state/my_streamers_providers.dart';
import '../../../widgets/loading_block.dart';
import '../../../widgets/search/refine.dart';
import '../../search/search_filters.dart' show eraName;
import 'movie_visuals.dart';
import 'my_streamers.dart';

/// Sunny's Buscar filters, under the kinds: "Filtros" with how many are
/// on, and each one that's on as a pill to take off. All of them live in
/// one sheet ([MovieRefineSheet]).
class MovieFilterBar extends ConsumerWidget {
  const MovieFilterBar({super.key, this.square = false});

  /// The square beside the field (true), or the row of filters that are on
  /// (false; nothing while none is).
  final bool square;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(movieFiltersProvider);
    final genre = ref.watch(movieFeedProvider.select((x) => x.genre));
    final filters = ref.read(movieFiltersProvider.notifier);
    void open() => showRefineSheet(context, const MovieRefineSheet());
    final active = <ActiveFilter>[
      if (genre != null)
        ActiveFilter(
          label: movieGenreName(l, genre),
          icon: Icons.theaters_rounded,
          onRemove: () =>
              ref.read(movieExploreGenreProvider.notifier).set(null),
        ),
      if (f.era case final era?)
        ActiveFilter(
          label: movieEraName(l, era),
          icon: Icons.history_toggle_off_rounded,
          onRemove: () => filters.set(f.copyWith(clearEra: true)),
        ),
      if (f.sort case final sort?)
        ActiveFilter(
          label: movieSortName(l, sort),
          icon: Icons.sort_rounded,
          onRemove: () => filters.set(f.copyWith(clearSort: true)),
        ),
      if (f.minRating case final n?)
        ActiveFilter(
          label: l.ratingAtLeast(n),
          icon: Icons.star_rounded,
          onRemove: () => filters.set(f.copyWith(clearRating: true)),
        ),
      if (f.streamers.isNotEmpty)
        ActiveFilter(
          label: streamersLabel(l, f.streamers, ref.watch(myStreamersProvider)),
          icon: Icons.live_tv_rounded,
          onRemove: () => filters.set(f.copyWith(streamers: const {})),
        ),
    ];
    if (square) {
      return FilterSquare(
        count: active.length,
        accent: SunnyColors.sol,
        onTap: open,
      );
    }
    if (active.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: RefineBar(
        withButton: false,
        accent: SunnyColors.sol,
        hint: l.movieFiltersHint,
        onOpen: open,
        onClear: () => clearMovieFilters(ref),
        active: active,
      ),
    );
  }
}

/// Every filter of Sunny's Buscar at once: genre, when it came out, the
/// order, the least rating and where it streams. Each tap applies.
class MovieRefineSheet extends ConsumerWidget {
  const MovieRefineSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(movieFiltersProvider);
    final filters = ref.read(movieFiltersProvider.notifier);
    final genre = ref.watch(movieFeedProvider.select((x) => x.genre));
    final series = ref.watch(movieSearchKindProvider) == SearchKind.series;
    final words = ref.watch(movieSearchQueryProvider).isNotEmpty;
    final natural = words ? GameSort.relevance : GameSort.popular;
    final streamers = ref.watch(movieStreamersProvider);
    final list = streamers.value ?? const <Streamer>[];
    final mine = ref.watch(myStreamersProvider);
    final onMine =
        mine.isNotEmpty &&
        f.streamers.length == mine.length &&
        f.streamers.containsAll(mine);
    const accent = SunnyColors.sol;

    IconData sortIcon(GameSort s) => switch (s) {
      GameSort.relevance => Icons.manage_search_rounded,
      GameSort.popular => Icons.local_fire_department_rounded,
      GameSort.rating => Icons.star_rounded,
      GameSort.newest => Icons.new_releases_rounded,
    };

    return RefineSheet(
      canClear: !f.isEmpty || genre != null,
      onClear: () => clearMovieFilters(ref),
      done: SunButton(
        label: l.filtersShow,
        icon: Icons.check_rounded,
        onPressed: () => Navigator.pop(context),
      ),
      sections: [
        RefineSection(
          title: l.filterGenre,
          icon: Icons.theaters_rounded,
          accent: accent,
          child: RefineChoices(
            children: [
              for (final g in MovieGenres.explore)
                if (!series || MovieGenres.series.contains(g))
                  RefineChip(
                    label: movieGenreName(l, g),
                    accent: accent,
                    selected: genre == g,
                    onTap: () => ref
                        .read(movieExploreGenreProvider.notifier)
                        .set(genre == g ? null : g),
                  ),
            ],
          ),
        ),
        RefineSection(
          title: l.filterEra,
          icon: Icons.history_toggle_off_rounded,
          accent: accent,
          child: RefineChoices(
            children: [
              for (final e in GameEra.values)
                RefineChip(
                  label: movieEraName(l, e),
                  icon: e == GameEra.upcoming
                      ? Icons.upcoming_rounded
                      : Icons.calendar_month_rounded,
                  accent: accent,
                  selected: f.era == e,
                  onTap: () => filters.set(
                    f.era == e
                        ? f.copyWith(clearEra: true)
                        : f.copyWith(era: e),
                  ),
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
              for (final s in GameSort.values)
                if (s != GameSort.relevance || words)
                  RefineChip(
                    label: movieSortName(l, s),
                    icon: sortIcon(s),
                    accent: accent,
                    selected: (f.sort ?? natural) == s,
                    // The natural order is no filter at all.
                    onTap: () => filters.set(
                      f.copyWith(sort: s, clearSort: s == natural),
                    ),
                  ),
            ],
          ),
        ),
        RefineSection(
          title: l.filterRating,
          icon: Icons.star_rounded,
          accent: accent,
          child: RefineChoices(
            children: [
              for (final n in MovieFilters.ratings)
                RefineChip(
                  label: l.ratingAtLeast(n),
                  icon: Icons.star_rounded,
                  accent: accent,
                  selected: f.minRating == n,
                  onTap: () => filters.set(
                    f.minRating == n
                        ? f.copyWith(clearRating: true)
                        : f.copyWith(minRating: n),
                  ),
                ),
            ],
          ),
        ),
        RefineSection(
          title: l.filterStreaming,
          icon: Icons.live_tv_rounded,
          accent: accent,
          child: RefineChoices(
            children: [
              // All of the Controller's own at once; or choose them.
              RefineChip(
                label: mine.isEmpty ? l.myStreamersPick : l.myStreamersTitle,
                icon: mine.isEmpty ? Icons.add_rounded : Icons.favorite_rounded,
                accent: accent,
                selected: onMine,
                onTap: () {
                  if (mine.isEmpty) {
                    showMyStreamersSheet(context);
                    return;
                  }
                  filters.set(
                    f.copyWith(streamers: onMine ? const {} : mine.toSet()),
                  );
                },
              ),
              // Several at once: what streams on any of them.
              for (final s in list)
                RefineChip(
                  label: s.name,
                  leading: StreamerLogo(streamer: s),
                  accent: accent,
                  selected: f.streamers.contains(s),
                  onTap: () => filters.set(
                    f.copyWith(
                      streamers: f.streamers.contains(s)
                          ? ({...f.streamers}..remove(s))
                          : {...f.streamers, s},
                    ),
                  ),
                ),
              if (streamers.isLoading)
                const SizedBox(
                  height: 44,
                  width: 120,
                  child: LoadingBlock(radius: AppRadius.pill),
                )
              else if (streamers.hasError || list.isEmpty)
                RefineChip(
                  label: l.streamersFailed,
                  icon: Icons.refresh_rounded,
                  accent: accent,
                  selected: false,
                  onTap: () => ref.invalidate(movieStreamersProvider),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Every filter off, the genre too.
void clearMovieFilters(WidgetRef ref) {
  ref.read(movieFiltersProvider.notifier).clear();
  ref.read(movieExploreGenreProvider.notifier).set(null);
}

String movieEraName(AppLocalizations l, GameEra e) =>
    e == GameEra.upcoming ? l.movieEraUpcoming : eraName(l, e);

String movieSortName(AppLocalizations l, GameSort s) => switch (s) {
  GameSort.relevance => l.sortRelevance,
  GameSort.popular => l.movieSortPopular,
  GameSort.rating => l.movieSortRating,
  GameSort.newest => l.movieSortNewest,
};

/// The services a filter asks for, as its pill says them: the
/// Controller's own, one by its name, or the first and how many more.
String streamersLabel(
  AppLocalizations l,
  Set<Streamer> streamers,
  List<Streamer> mine,
) {
  if (mine.isNotEmpty &&
      streamers.length == mine.length &&
      streamers.containsAll(mine)) {
    return l.myStreamersTitle;
  }
  final first = streamers.first.name;
  return streamers.length == 1
      ? first
      : l.streamersMore(first, streamers.length - 1);
}
