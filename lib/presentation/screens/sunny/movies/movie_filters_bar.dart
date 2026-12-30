import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie_filters.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../state/my_streamers_providers.dart';
import '../../../state/search_page_providers.dart'
    show movieFilterGenresProvider;
import '../../../widgets/loading_block.dart';
import '../../../widgets/search/pick_grid.dart';
import '../../../widgets/search/refine.dart';
import '../../../widgets/season/festivity_glyph.dart';
import '../../../widgets/sky/sun_orbits.dart' show orbitHue;
import '../../search/search_filters.dart'
    show FestivitySection, eraName, showLabel;
import 'movie_visuals.dart';
import 'my_streamers.dart';

/// Sunny's Buscar filters, under the kinds: "Filtros" with how many are
/// on, and each one that's on as a pill to take off. All of them live in
/// one sheet ([MovieRefineSheet]).
class MovieFilterBar extends ConsumerWidget {
  const MovieFilterBar({super.key, this.square = false, this.away = false});

  /// Not of use now (looking for people): the row folds away.
  final bool away;

  /// The square beside the field (true), or the row of filters that are on
  /// (false; nothing while none is).
  final bool square;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(movieFiltersProvider);
    final genre = ref.watch(moviePickedGenreProvider);
    final filters = ref.read(movieFiltersProvider.notifier);
    void open() => showRefineSheet(context, const MovieRefineSheet());
    final active = <ActiveFilter>[
      if (genre != null)
        ActiveFilter(
          label: movieGenreName(l, genre),
          icon: movieGenreIcon(genre),
          onRemove: () =>
              ref.read(movieExploreGenreProvider.notifier).set(null),
        ),
      if (f.era case final era?)
        ActiveFilter(
          label: movieEraName(l, era),
          icon: Icons.history_toggle_off_rounded,
          onRemove: () => filters.set(f.copyWith(clearEra: true)),
        ),
      if (f.festivity case final x?)
        ActiveFilter(
          label: festivityName(l, x),
          icon: festivityIcon(x),
          onRemove: () => filters.set(f.copyWith(clearFestivity: true)),
        ),
      if (f.cartoons)
        ActiveFilter(
          label: l.movieFilterCartoons,
          icon: Icons.castle_rounded,
          onRemove: () => filters.set(f.copyWith(cartoons: false)),
        ),
      if (f.short)
        ActiveFilter(
          label: l.filterShort,
          icon: Icons.nights_stay_rounded,
          onRemove: () => filters.set(f.copyWith(short: false)),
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
      // The services are asked for already: the sheet opens with them.
      ref.listen(movieStreamersProvider, (_, _) {});
      return FilterSquare(
        count: active.length,
        accent: SunnyColors.sol,
        onTap: open,
      );
    }
    return UnfoldingRow(
      child: away || active.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: RefineBar(
                withButton: false,
                accent: SunnyColors.sol,
                hint: l.movieFiltersHint,
                onOpen: open,
                onClear: () => clearMovieFilters(ref),
                active: active,
              ),
            ),
    );
  }
}

/// Every filter of Sunny's Buscar at once: genre, when it came out, where
/// it streams, the order and the least rating. Each tap applies.
///
/// Each section follows only its own filter, and keeps its chips: a tap
/// redraws the chip that was on and the one that is now, not the sheet.
class MovieRefineSheet extends ConsumerWidget {
  const MovieRefineSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final empty = ref.watch(movieFiltersProvider.select((f) => f.isEmpty));
    final genre = ref.watch(moviePickedGenreProvider);
    return RefineSheet(
      canClear: !empty || genre != null,
      onClear: () => clearMovieFilters(ref),
      done: const _ShowButton(),
      sections: const [
        _GenreSection(),
        _EraSection(),
        _StreamSection(),
        _FestivitySection(),
        _SortSection(),
        _RatingSection(),
      ],
    );
  }
}

/// Closes the sheet, saying how many are waiting behind it.
class _ShowButton extends ConsumerWidget {
  const _ShowButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(movieFeedProvider);
    final asked =
        feed.query.isNotEmpty || feed.genre != null || !feed.filters.isEmpty;
    final paged = asked ? ref.watch(movieFeedPagesProvider(feed)) : null;
    final owned = ref.watch(searchHideOwnedProvider)
        ? ref.watch(ownedMovieProvider)
        : null;
    return SunButton(
      label: showLabel(
        context.l,
        paged,
        visible: owned == null ? null : (MovieResult r) => owned(r) == null,
        // Words are filtered as they come: how many is known at the end.
        total: feed.query.isEmpty ? paged?.total : null,
      ),
      icon: Icons.check_rounded,
      onPressed: () => Navigator.pop(context),
    );
  }
}

const _accent = SunnyColors.sol;

/// The filters as they are at the moment of a tap.
MovieFilters _now(WidgetRef ref) => ref.read(movieFiltersProvider);
void _set(WidgetRef ref, MovieFilters f) =>
    ref.read(movieFiltersProvider.notifier).set(f);

/// The genres as cards, each in the color of its orbit, the ones the
/// Controller keeps the most first; only those the kind picked has.
class _GenreSection extends ConsumerWidget {
  const _GenreSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final genre = ref.watch(moviePickedGenreProvider);
    return PickGrid(
      title: l.filterGenre,
      icon: Icons.theaters_rounded,
      accent: _accent,
      picks: [
        for (final g in ref.watch(movieFilterGenresProvider))
          Pick(
            label: movieGenreName(l, g),
            icon: movieGenreIcon(g),
            color: orbitHue(g),
            selected: genre == g,
            onTap: () {
              final now = ref.read(moviePickedGenreProvider);
              ref
                  .read(movieExploreGenreProvider.notifier)
                  .set(now == g ? null : g);
            },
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
    final era = ref.watch(movieFiltersProvider.select((f) => f.era));
    return PickGrid(
      title: l.filterEra,
      icon: Icons.history_toggle_off_rounded,
      accent: _accent,
      picks: [
        for (final (i, e) in GameEra.values.indexed)
          Pick(
            label: movieEraName(l, e),
            icon: e == GameEra.upcoming ? Icons.upcoming_rounded : null,
            // From the newest to the oldest, one light into the other.
            color: Color.lerp(
              SunnyColors.sol,
              SunnyColors.alba,
              i / (GameEra.values.length - 1),
            )!,
            selected: era == e,
            onTap: () {
              final f = _now(ref);
              _set(
                ref,
                f.era == e ? f.copyWith(clearEra: true) : f.copyWith(era: e),
              );
            },
          ),
      ],
    );
  }
}

class _FestivitySection extends ConsumerWidget {
  const _FestivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) => FestivitySection(
    accent: _accent,
    selected: ref.watch(movieFiltersProvider.select((f) => f.festivity)),
    onPick: (x) =>
        _set(ref, _now(ref).copyWith(festivity: x, clearFestivity: x == null)),
  );
}

class _SortSection extends ConsumerStatefulWidget {
  const _SortSection();
  @override
  ConsumerState<_SortSection> createState() => _SortSectionState();
}

class _SortSectionState extends ConsumerState<_SortSection> {
  final _chips = ChipKeep();

  static IconData _icon(GameSort s) => switch (s) {
    GameSort.relevance => Icons.manage_search_rounded,
    GameSort.popular => Icons.local_fire_department_rounded,
    GameSort.rating => Icons.star_rounded,
    GameSort.newest => Icons.new_releases_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final sort = ref.watch(movieFiltersProvider.select((f) => f.sort));
    final words = ref.watch(
      movieSearchQueryProvider.select((q) => q.isNotEmpty),
    );
    final natural = words ? GameSort.relevance : GameSort.popular;
    return RefineSection(
      title: l.filterSort,
      icon: Icons.sort_rounded,
      accent: _accent,
      child: RefineChoices(
        children: [
          for (final s in GameSort.values)
            if (s != GameSort.relevance || words)
              _chips(
                s,
                (sort ?? natural) == s,
                (l, natural),
                () => RefineChip(
                  label: movieSortName(l, s),
                  icon: _icon(s),
                  accent: _accent,
                  selected: (sort ?? natural) == s,
                  // The natural order is no filter at all.
                  onTap: () => _set(
                    ref,
                    _now(ref).copyWith(sort: s, clearSort: s == natural),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _RatingSection extends ConsumerStatefulWidget {
  const _RatingSection();
  @override
  ConsumerState<_RatingSection> createState() => _RatingSectionState();
}

class _RatingSectionState extends ConsumerState<_RatingSection> {
  final _chips = ChipKeep();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final least = ref.watch(movieFiltersProvider.select((f) => f.minRating));
    return RefineSection(
      title: l.filterRating,
      icon: Icons.star_rounded,
      accent: _accent,
      child: RefineChoices(
        children: [
          for (final n in MovieFilters.ratings)
            _chips(
              n,
              least == n,
              l,
              () => RefineChip(
                label: l.ratingAtLeast(n),
                icon: Icons.star_rounded,
                accent: _accent,
                selected: least == n,
                onTap: () {
                  final f = _now(ref);
                  _set(
                    ref,
                    f.minRating == n
                        ? f.copyWith(clearRating: true)
                        : f.copyWith(minRating: n),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Where it streams, several at once: what's on any of them. The
/// Controller's own all together first, or a way to choose them.
class _StreamSection extends ConsumerWidget {
  const _StreamSection();

  static bool _onMine(Set<Streamer> picked, List<Streamer> mine) =>
      mine.isNotEmpty &&
      picked.length == mine.length &&
      picked.containsAll(mine);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final picked = ref.watch(movieFiltersProvider.select((f) => f.streamers));
    final streamers = ref.watch(movieStreamersProvider);
    final list = streamers.value ?? const <Streamer>[];
    final mine = ref.watch(myStreamersProvider);
    return PickGrid(
      title: l.filterStreaming,
      icon: Icons.live_tv_rounded,
      accent: _accent,
      picks: [
        Pick(
          label: mine.isEmpty ? l.myStreamersPick : l.myStreamersTitle,
          icon: mine.isEmpty ? Icons.add_rounded : Icons.favorite_rounded,
          color: _accent,
          selected: _onMine(picked, mine),
          onTap: () {
            final mine = ref.read(myStreamersProvider);
            if (mine.isEmpty) {
              showMyStreamersSheet(context);
              return;
            }
            final f = _now(ref);
            _set(
              ref,
              f.copyWith(
                streamers: _onMine(f.streamers, mine) ? const {} : mine.toSet(),
              ),
            );
          },
        ),
        for (final s in list)
          Pick(
            label: s.name,
            mark: StreamerLogo(streamer: s),
            color: SunnyColors.solDeep,
            selected: picked.contains(s),
            onTap: () {
              final f = _now(ref);
              _set(
                ref,
                f.copyWith(
                  streamers: f.streamers.contains(s)
                      ? ({...f.streamers}..remove(s))
                      : {...f.streamers, s},
                ),
              );
            },
          ),
        if (!streamers.isLoading && list.isEmpty)
          Pick(
            label: l.streamersFailed,
            icon: Icons.refresh_rounded,
            color: _accent,
            selected: false,
            onTap: () => ref.invalidate(movieStreamersProvider),
          ),
      ],
      end: streamers.isLoading && list.isEmpty
          ? const LoadingBlock(height: 56, radius: 16)
          : null,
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
