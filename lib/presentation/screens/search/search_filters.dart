import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/catalog.dart';
import '../../widgets/glass/glass.dart' show SeronButton;
import '../../../domain/entities/game_filters.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/genre_icons.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/glass/glass_controls.dart';
import '../../../l10n/l10n.dart';

/// Buscar's filters, in a row under the field: consoles, genre, era,
/// order, and leaving out what's already yours. Each opens its choices.
class SearchFilterBar extends ConsumerWidget {
  const SearchFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(gameFiltersProvider);
    final hide = ref.watch(gameSearchHideOwnedProvider);
    final words = ref.watch(searchQueryProvider).isNotEmpty;
    final families = [
      for (final x in GameFilters.filterable)
        if (f.families.contains(x)) x.label,
    ];
    // All in sight, in as many rows as they need: none hides off the edge.
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        GlassChip(
          icon: Icons.sports_esports_rounded,
          label: families.isEmpty
              ? l.filterPlatform
              : families.length == 1
              ? families.single
              : '${families.first} +${families.length - 1}',
          selected: families.isNotEmpty,
          onTap: () => _sheet(context, const _PlatformChoices()),
        ),
        GlassChip(
          icon: f.genre == null ? Icons.category_rounded : genreIcon(f.genre!),
          label: f.genre == null ? l.filterGenre : l.genre(f.genre!),
          selected: f.genre != null,
          color: AppColors.astral,
          onTap: () => _sheet(context, const _GenreChoices()),
        ),
        GlassChip(
          icon: Icons.history_toggle_off_rounded,
          label: f.era == null ? l.filterEra : eraName(l, f.era!),
          selected: f.era != null,
          color: AppColors.completo,
          onTap: () => _sheet(context, const _EraChoices()),
        ),
        GlassChip(
          icon: Icons.sort_rounded,
          label: f.sort == null ? l.filterSort : sortName(l, f.sort!),
          selected: f.sort != null,
          color: AppColors.seron,
          onTap: () => _sheet(context, _SortChoices(words: words)),
        ),
        GlassChip(
          icon: hide ? Icons.visibility_off_rounded : Icons.visibility_rounded,
          label: l.filterHideOwned,
          selected: hide,
          color: AppColors.comprado,
          onTap: () {
            HapticFeedback.selectionClick();
            setGameSearchHideOwned(ref, !hide);
          },
        ),
        if (f.count > 1) ...[
          GlassChip(
            icon: Icons.filter_alt_off_rounded,
            label: l.filtersClear,
            selected: false,
            color: AppColors.lunaDim,
            onTap: () => ref.read(gameFiltersProvider.notifier).clear(),
          ),
        ],
      ],
    );
  }

  static Future<void> _sheet(BuildContext context, Widget child) =>
      showGlassSheet<void>(context, builder: (_) => child);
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

/// Consoles: several at once; the grid follows each tap.
class _PlatformChoices extends ConsumerWidget {
  const _PlatformChoices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(gameFiltersProvider);
    final filters = ref.read(gameFiltersProvider.notifier);
    return FilterChoices(
      title: l.filterPlatform,
      done: true,
      options: [
        FilterChoice(
          leading: const Icon(Icons.all_inclusive_rounded, size: 20),
          label: l.filterAny,
          selected: f.families.isEmpty,
          onTap: () => filters.set(f.copyWith(families: const {})),
        ),
        for (final x in GameFilters.filterable)
          FilterChoice(
            leading: PlatformGlyph(x, size: 18),
            label: x.label,
            selected: f.families.contains(x),
            check: true,
            onTap: () => filters.toggleFamily(x),
          ),
      ],
    );
  }
}

/// One genre, or any.
class _GenreChoices extends ConsumerWidget {
  const _GenreChoices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(gameFiltersProvider);
    final filters = ref.read(gameFiltersProvider.notifier);
    void pick(String? g) {
      filters.set(f.copyWith(genre: g, clearGenre: g == null));
      Navigator.pop(context);
    }

    return FilterChoices(
      title: l.filterGenre,
      options: [
        FilterChoice(
          leading: const Icon(Icons.all_inclusive_rounded, size: 20),
          label: l.filterAny,
          selected: f.genre == null,
          onTap: () => pick(null),
        ),
        for (final g in Catalog.genres)
          FilterChoice(
            leading: Icon(genreIcon(g), size: 18),
            label: l.genre(g),
            selected: f.genre == g,
            onTap: () => pick(g),
          ),
      ],
    );
  }
}

class _EraChoices extends ConsumerWidget {
  const _EraChoices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(gameFiltersProvider);
    final filters = ref.read(gameFiltersProvider.notifier);
    void pick(GameEra? e) {
      filters.set(f.copyWith(era: e, clearEra: e == null));
      Navigator.pop(context);
    }

    return FilterChoices(
      title: l.filterEra,
      options: [
        FilterChoice(
          leading: const Icon(Icons.all_inclusive_rounded, size: 20),
          label: l.filterAny,
          selected: f.era == null,
          onTap: () => pick(null),
        ),
        for (final e in GameEra.values)
          FilterChoice(
            leading: Icon(
              e == GameEra.upcoming
                  ? Icons.rocket_launch_rounded
                  : Icons.calendar_month_rounded,
              size: 18,
            ),
            label: eraName(l, e),
            selected: f.era == e,
            onTap: () => pick(e),
          ),
      ],
    );
  }
}

class _SortChoices extends ConsumerWidget {
  const _SortChoices({required this.words});

  /// Words are searched: relevance is the natural order.
  final bool words;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(gameFiltersProvider);
    final filters = ref.read(gameFiltersProvider.notifier);
    final natural = words ? GameSort.relevance : GameSort.popular;
    void pick(GameSort s) {
      // The natural order is no filter at all.
      filters.set(f.copyWith(sort: s, clearSort: s == natural));
      Navigator.pop(context);
    }

    IconData icon(GameSort s) => switch (s) {
      GameSort.relevance => Icons.manage_search_rounded,
      GameSort.popular => Icons.local_fire_department_rounded,
      GameSort.rating => Icons.star_rounded,
      GameSort.newest => Icons.new_releases_rounded,
    };
    return FilterChoices(
      title: l.filterSort,
      options: [
        for (final s in GameSort.values)
          if (s != GameSort.relevance || words)
            FilterChoice(
              leading: Icon(icon(s), size: 18),
              label: sortName(l, s),
              selected: (f.sort ?? natural) == s,
              onTap: () => pick(s),
            ),
      ],
    );
  }
}

class FilterChoice {
  const FilterChoice({
    required this.leading,
    required this.label,
    required this.selected,
    required this.onTap,
    this.check = false,
  });

  final Widget leading;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// A box that ticks (several can be on) instead of a single mark.
  final bool check;
}

/// A sheet of choices; [done] adds "Listo" (for several at once).
/// Shared by both Buscar tabs ([accent]: Sunny's own color).
class FilterChoices extends StatelessWidget {
  const FilterChoices({
    super.key,
    required this.title,
    required this.options,
    this.done = false,
    this.accent = AppColors.seron,
  });

  final String title;
  final List<FilterChoice> options;
  final bool done;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppFonts.display(size: AppFontSize.headline)),
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final o in options)
                  Semantics(
                    button: true,
                    selected: o.selected,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        o.onTap();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.md - 2,
                        ),
                        child: Row(
                          children: [
                            IconTheme(
                              data: IconThemeData(
                                color: o.selected ? accent : AppColors.lunaDim,
                              ),
                              child: SizedBox(
                                width: 28,
                                child: Center(child: o.leading),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                o.label,
                                style: AppFonts.ui(
                                  size: AppFontSize.bodyLg,
                                  weight: o.selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: o.selected
                                      ? AppColors.luna
                                      : AppColors.lunaDim,
                                ),
                              ),
                            ),
                            Icon(
                              o.check
                                  ? (o.selected
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded)
                                  : Icons.check_rounded,
                              size: 20,
                              color: o.selected
                                  ? accent
                                  : (o.check
                                        ? AppColors.lunaFaint
                                        : Colors.transparent),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (done) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: SeronButton(
                label: context.l.done,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
