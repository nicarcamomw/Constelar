import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/catalog.dart';
import '../../widgets/glass/glass.dart' show SeronButton;
import '../../../domain/entities/game_filters.dart';
import '../../../domain/entities/game_result.dart';
import '../../../domain/logic/festivity.dart';
import '../../state/movie_providers.dart' show Paged;
import '../../state/search_doors_providers.dart' show gameCountProvider;
import '../../state/search_providers.dart';
import '../../widgets/game/genre_icons.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/search/refine.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../../../l10n/l10n.dart';

/// Buscar's filters, under the field: "Filtros" with how many are on, and
/// each one that's on as a pill to take off. All of them live in one sheet
/// ([GameRefineSheet]).
class SearchFilterBar extends ConsumerWidget {
  const SearchFilterBar({super.key, this.square = false});

  /// The square beside the field (true), or the row of filters that are on
  /// under it (false; nothing while none is).
  final bool square;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(gameFiltersProvider);
    final hide = ref.watch(gameSearchHideOwnedProvider);
    final filters = ref.read(gameFiltersProvider.notifier);
    void open() => showRefineSheet(context, const GameRefineSheet());
    final active = _active(context, ref, f, hide, filters);
    if (square) {
      return FilterSquare(
        count: active.length,
        accent: AppColors.seron,
        onTap: open,
      );
    }
    return UnfoldingRow(
      child: active.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: RefineBar(
                withButton: false,
                accent: AppColors.seron,
                hint: l.gameFiltersHint,
                onOpen: open,
                onClear: () {
                  filters.clear();
                  setGameSearchHideOwned(ref, false);
                },
                active: active,
              ),
            ),
    );
  }

  List<ActiveFilter> _active(
    BuildContext context,
    WidgetRef ref,
    GameFilters f,
    bool hide,
    GameFiltersNotifier filters,
  ) {
    final l = context.l;
    return [
      // One alone is the bar's, right above.
      for (final x in GameFilters.filterable)
        if (f.families.length > 1 && f.families.contains(x))
          ActiveFilter(
            label: x.label,
            icon: Icons.sports_esports_rounded,
            onRemove: () => filters.toggleFamily(x),
          ),
      if (f.genre case final g?)
        ActiveFilter(
          label: l.genre(g),
          icon: genreIcon(g),
          onRemove: () => filters.set(f.copyWith(clearGenre: true)),
        ),
      if (f.era case final e?)
        ActiveFilter(
          label: eraName(l, e),
          icon: Icons.history_toggle_off_rounded,
          onRemove: () => filters.set(f.copyWith(clearEra: true)),
        ),
      if (f.festivity case final x?)
        ActiveFilter(
          label: festivityName(l, x),
          icon: festivityIcon(x),
          onRemove: () => filters.set(f.copyWith(clearFestivity: true)),
        ),
      if (f.short)
        ActiveFilter(
          label: l.filterShort,
          icon: Icons.nights_stay_rounded,
          onRemove: () => filters.set(f.copyWith(short: false)),
        ),
      if (f.sort case final s?)
        ActiveFilter(
          label: sortName(l, s),
          icon: Icons.sort_rounded,
          onRemove: () => filters.set(f.copyWith(clearSort: true)),
        ),
      if (hide)
        ActiveFilter(
          label: l.hidingOwned,
          icon: Icons.visibility_off_rounded,
          onRemove: () => setGameSearchHideOwned(ref, false),
        ),
    ];
  }
}

/// Every filter of Tsuki's Buscar at once: consoles (several), genre, era,
/// order, and leaving out what's already yours. Each tap applies.
///
/// Each section follows only its own filter, and keeps its chips: a tap
/// redraws the chip that was on and the one that is now, not the sheet.
class GameRefineSheet extends ConsumerWidget {
  const GameRefineSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final some = ref.watch(gameFiltersProvider.select((f) => f.count > 0));
    final hide = ref.watch(gameSearchHideOwnedProvider);
    return RefineSheet(
      canClear: some || hide,
      onClear: () {
        ref.read(gameFiltersProvider.notifier).clear();
        setGameSearchHideOwned(ref, false);
      },
      done: const Center(child: _ShowButton()),
      sections: const [
        _PlatformSection(),
        _GenreSection(),
        _EraSection(),
        _FestivitySection(),
        _SortSection(),
        _HideOwnedSection(),
      ],
    );
  }
}

/// Closes the sheet, saying how many are waiting behind it.
class _ShowButton extends ConsumerWidget {
  const _ShowButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(gameFeedProvider);
    final asked = feed.query.isNotEmpty || !feed.filters.isEmpty;
    final paged = asked ? ref.watch(gameBrowsePagesProvider(feed)) : null;
    final owned = ref.watch(gameSearchHideOwnedProvider)
        ? ref.watch(libraryByIgdbProvider)
        : null;
    // Only for a list that goes on: a whole one is counted as it is.
    final about =
        paged != null && paged.started && paged.hasMore && feed.query.isEmpty;
    return SeronButton(
      label: showLabel(
        context.l,
        paged,
        visible: owned == null ? null : (GameResult r) => owned[r.id] == null,
        total: about ? ref.watch(gameCountProvider(feed.filters)).value : null,
      ),
      icon: Icons.check_rounded,
      onPressed: () => Navigator.pop(context),
    );
  }
}

/// What the button out of the filters says: how many are left, when all of
/// them have come ([visible]: only those shown), or about how many of
/// [total]; else, only that they're there. With nothing asked ([paged]
/// null), that it's done.
String showLabel<T>(
  AppLocalizations l,
  Paged<T>? paged, {
  bool Function(T)? visible,
  int? total,
}) {
  if (paged == null) return l.done;
  if (paged.done) {
    return l.filtersShowExact(
      visible == null ? paged.items.length : paged.items.where(visible).length,
    );
  }
  // How many of theirs are among them, no one says.
  if (!paged.started || total == null || total < 1 || visible != null) {
    return l.filtersShow;
  }
  return l.filtersShowAbout(roughly(total));
}

/// [n] as it's said out loud: its first two figures.
int roughly(int n) {
  var unit = 1;
  while (n ~/ unit >= 100) {
    unit *= 10;
  }
  return n ~/ unit * unit;
}

const _accent = AppColors.seron;

/// The filters as they are at the moment of a tap.
GameFilters _now(WidgetRef ref) => ref.read(gameFiltersProvider);
void _set(WidgetRef ref, GameFilters f) =>
    ref.read(gameFiltersProvider.notifier).set(f);

class _PlatformSection extends ConsumerStatefulWidget {
  const _PlatformSection();
  @override
  ConsumerState<_PlatformSection> createState() => _PlatformSectionState();
}

class _PlatformSectionState extends ConsumerState<_PlatformSection> {
  final _chips = ChipKeep();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final families = ref.watch(gameFiltersProvider.select((f) => f.families));
    return RefineSection(
      title: l.filterPlatform,
      icon: Icons.sports_esports_rounded,
      child: RefineChoices(
        children: [
          for (final x in GameFilters.filterable)
            _chips(
              x,
              families.contains(x),
              null,
              () => RefineChip(
                label: x.label,
                leading: PlatformGlyph(x, size: 16),
                accent: _accent,
                selected: families.contains(x),
                onTap: () =>
                    ref.read(gameFiltersProvider.notifier).toggleFamily(x),
              ),
            ),
        ],
      ),
    );
  }
}

class _GenreSection extends ConsumerStatefulWidget {
  const _GenreSection();
  @override
  ConsumerState<_GenreSection> createState() => _GenreSectionState();
}

class _GenreSectionState extends ConsumerState<_GenreSection> {
  final _chips = ChipKeep();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final genre = ref.watch(gameFiltersProvider.select((f) => f.genre));
    return RefineSection(
      title: l.filterGenre,
      icon: Icons.category_rounded,
      child: RefineChoices(
        children: [
          for (final g in Catalog.genres)
            _chips(
              g,
              genre == g,
              l,
              () => RefineChip(
                label: l.genre(g),
                icon: genreIcon(g),
                accent: _accent,
                selected: genre == g,
                onTap: () {
                  final f = _now(ref);
                  _set(
                    ref,
                    f.genre == g
                        ? f.copyWith(clearGenre: true)
                        : f.copyWith(genre: g),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _EraSection extends ConsumerStatefulWidget {
  const _EraSection();
  @override
  ConsumerState<_EraSection> createState() => _EraSectionState();
}

class _EraSectionState extends ConsumerState<_EraSection> {
  final _chips = ChipKeep();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final era = ref.watch(gameFiltersProvider.select((f) => f.era));
    return RefineSection(
      title: l.filterEra,
      icon: Icons.history_toggle_off_rounded,
      child: RefineChoices(
        children: [
          for (final e in GameEra.values)
            _chips(
              e,
              era == e,
              l,
              () => RefineChip(
                label: eraName(l, e),
                icon: e == GameEra.upcoming
                    ? Icons.rocket_launch_rounded
                    : Icons.calendar_month_rounded,
                accent: _accent,
                selected: era == e,
                onTap: () {
                  final f = _now(ref);
                  _set(
                    ref,
                    f.era == e
                        ? f.copyWith(clearEra: true)
                        : f.copyWith(era: e),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _FestivitySection extends ConsumerWidget {
  const _FestivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) => FestivitySection(
    accent: _accent,
    selected: ref.watch(gameFiltersProvider.select((f) => f.festivity)),
    onPick: (x) =>
        _set(ref, _now(ref).copyWith(festivity: x, clearFestivity: x == null)),
  );
}

/// The times of the year in either world's filters: one at a time, and the
/// one that's on, tapped, is taken off.
class FestivitySection extends StatefulWidget {
  const FestivitySection({
    super.key,
    required this.accent,
    required this.selected,
    required this.onPick,
  });

  final Color accent;
  final Festivity? selected;
  final ValueChanged<Festivity?> onPick;

  @override
  State<FestivitySection> createState() => _FestivitySectionState();
}

class _FestivitySectionState extends State<FestivitySection> {
  final _chips = ChipKeep();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return RefineSection(
      title: l.filterFestivity,
      icon: Icons.celebration_rounded,
      accent: widget.accent,
      child: RefineChoices(
        children: [
          for (final f in Festivity.values)
            _chips(
              f,
              widget.selected == f,
              l,
              () => RefineChip(
                label: festivityName(l, f),
                leading: FestivityGlyph(
                  f,
                  color: widget.selected == f
                      ? widget.accent
                      : AppColors.lunaDim,
                  size: 16,
                ),
                accent: widget.accent,
                selected: widget.selected == f,
                onTap: () => widget.onPick(widget.selected == f ? null : f),
              ),
            ),
        ],
      ),
    );
  }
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
    final sort = ref.watch(gameFiltersProvider.select((f) => f.sort));
    final words = ref.watch(searchQueryProvider.select((q) => q.isNotEmpty));
    final natural = words ? GameSort.relevance : GameSort.popular;
    return RefineSection(
      title: l.filterSort,
      icon: Icons.sort_rounded,
      child: RefineChoices(
        children: [
          for (final s in GameSort.values)
            if (s != GameSort.relevance || words)
              _chips(
                s,
                (sort ?? natural) == s,
                (l, natural),
                () => RefineChip(
                  label: sortName(l, s),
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

class _HideOwnedSection extends ConsumerWidget {
  const _HideOwnedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final hide = ref.watch(gameSearchHideOwnedProvider);
    return RefineSection(
      title: l.filterHideOwned,
      icon: Icons.visibility_off_rounded,
      child: RefineChoices(
        children: [
          RefineChip(
            label: l.filterHideOwned,
            icon: hide
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            accent: AppColors.comprado,
            selected: hide,
            onTap: () => setGameSearchHideOwned(ref, !hide),
          ),
        ],
      ),
    );
  }
}

String eraName(AppLocalizations l, GameEra e) => switch (e) {
  GameEra.upcoming => l.eraUpcoming,
  GameEra.y2020s => l.era2020s,
  GameEra.y2010s => l.era2010s,
  GameEra.y2000s => l.era2000s,
  GameEra.y1990s => l.era1990s,
  GameEra.classic => l.eraClassic,
};

String sortName(AppLocalizations l, GameSort s) => switch (s) {
  GameSort.relevance => l.sortRelevance,
  GameSort.popular => l.sortPopular,
  GameSort.rating => l.sortRating,
  GameSort.newest => l.sortNewest,
};
