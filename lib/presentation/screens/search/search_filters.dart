import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/catalog.dart';
import '../../widgets/glass/glass.dart' show SeronButton;
import '../../../domain/entities/game_filters.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/genre_icons.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/search/refine.dart';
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
    if (active.isEmpty) return const SizedBox.shrink();
    return Padding(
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
      for (final x in GameFilters.filterable)
        if (f.families.contains(x))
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
class GameRefineSheet extends ConsumerWidget {
  const GameRefineSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(gameFiltersProvider);
    final filters = ref.read(gameFiltersProvider.notifier);
    final hide = ref.watch(gameSearchHideOwnedProvider);
    final words = ref.watch(searchQueryProvider).isNotEmpty;
    final natural = words ? GameSort.relevance : GameSort.popular;
    const accent = AppColors.seron;

    IconData sortIcon(GameSort s) => switch (s) {
      GameSort.relevance => Icons.manage_search_rounded,
      GameSort.popular => Icons.local_fire_department_rounded,
      GameSort.rating => Icons.star_rounded,
      GameSort.newest => Icons.new_releases_rounded,
    };

    return RefineSheet(
      canClear: f.count > 0 || hide,
      onClear: () {
        filters.clear();
        setGameSearchHideOwned(ref, false);
      },
      done: Center(
        child: SeronButton(
          label: l.filtersShow,
          icon: Icons.check_rounded,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      sections: [
        RefineSection(
          title: l.filterPlatform,
          icon: Icons.sports_esports_rounded,
          child: RefineChoices(
            children: [
              for (final x in GameFilters.filterable)
                RefineChip(
                  label: x.label,
                  leading: PlatformGlyph(x, size: 16),
                  accent: accent,
                  selected: f.families.contains(x),
                  onTap: () => filters.toggleFamily(x),
                ),
            ],
          ),
        ),
        RefineSection(
          title: l.filterGenre,
          icon: Icons.category_rounded,
          child: RefineChoices(
            children: [
              for (final g in Catalog.genres)
                RefineChip(
                  label: l.genre(g),
                  icon: genreIcon(g),
                  accent: accent,
                  selected: f.genre == g,
                  onTap: () => filters.set(
                    f.genre == g
                        ? f.copyWith(clearGenre: true)
                        : f.copyWith(genre: g),
                  ),
                ),
            ],
          ),
        ),
        RefineSection(
          title: l.filterEra,
          icon: Icons.history_toggle_off_rounded,
          child: RefineChoices(
            children: [
              for (final e in GameEra.values)
                RefineChip(
                  label: eraName(l, e),
                  icon: e == GameEra.upcoming
                      ? Icons.rocket_launch_rounded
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
          child: RefineChoices(
            children: [
              for (final s in GameSort.values)
                if (s != GameSort.relevance || words)
                  RefineChip(
                    label: sortName(l, s),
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
        ),
      ],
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
