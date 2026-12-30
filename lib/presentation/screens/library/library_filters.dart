import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/library_query.dart';
import '../../../l10n/l10n.dart';
import '../../state/library_providers.dart';
import '../../state/library_view_providers.dart';
import '../../state/worlds_providers.dart';
import '../../state/search_page_providers.dart' show gameFilterGenresProvider;
import '../../widgets/game/genre_icons.dart';
import '../../widgets/game/platform_icons.dart';
import '../../widgets/search/pick_grid.dart';
import '../../widgets/search/refine.dart';
import '../../widgets/sky/asobi_sky.dart' show constellationHue;

const _accent = AppColors.seron;

LibraryQueryNotifier _filters(WidgetRef ref) =>
    ref.read(libraryQueryProvider.notifier);

/// Tsuki's library filters at once, as the ones in Buscar: the consoles and
/// the genres as cards, how long, the order, only what's owned, and (all
/// together) covers or a list. They add up, and each tap shows at once.
///
/// Each section follows only its own filter: a tap redraws the card it
/// changes, not the sheet.
class LibraryRefineSheet extends ConsumerWidget {
  const LibraryRefineSheet({super.key, this.shelf});

  /// The one shelf behind the sheet; none, the whole library.
  final GameStatus? shelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(libraryQueryProvider);
    final shelves = ref.watch(tsukiShelvesProvider);
    final kinds = ref.watch(gameKindsProvider);
    final times = ref.watch(libraryTimesProvider).value ?? const {};
    // What's behind the sheet, counted as it's shown there.
    final behind = shelf != null
        ? query.copyWith(status: shelf, search: '')
        : shelves
        ? query.copyWith(status: null)
        : query;
    final found = behind
        .apply(ref.watch(gamesProvider).value ?? const [], times: times)
        .length;
    return RefineSheet(
      canClear: query.narrowing > 0 || query.sort != LibrarySort.recientes,
      onClear: _filters(ref).clearNarrowing,
      found: context.l.foundWorlds(found),
      sections: [
        // One console or one genre in the whole library is no choice.
        if (kinds.families.length > 1 || query.families.isNotEmpty)
          const _PlatformSection(),
        if (kinds.genres.length > 1 || query.genres.isNotEmpty)
          const _GenreSection(),
        // Only once some time is known: without any, nothing would fit.
        if (times.isNotEmpty || query.maxHours != null) const _LengthSection(),
        const _SortSection(),
        const _OwnedSection(),
        if (!shelves) const _LayoutSection(),
      ],
    );
  }
}

class _PlatformSection extends ConsumerWidget {
  const _PlatformSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kept = ref.watch(gameKindsProvider.select((k) => k.families));
    final picked = ref.watch(libraryQueryProvider.select((q) => q.families));
    return PickGrid(
      title: context.l.filterPlatform,
      icon: Icons.sports_esports_rounded,
      accent: _accent,
      picks: [
        for (final x in PlatformFamily.values)
          if (kept.contains(x) || picked.contains(x))
            Pick(
              label: x.label,
              mark: PlatformGlyph(x, size: 20, color: AppColors.astral),
              color: AppColors.astral,
              selected: picked.contains(x),
              onTap: () => _filters(ref).toggleFamily(x),
            ),
      ],
    );
  }
}

/// Each genre in the color of its constellation, the ones kept the most
/// first.
class _GenreSection extends ConsumerWidget {
  const _GenreSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final kept = ref.watch(gameKindsProvider.select((k) => k.genres));
    final picked = ref.watch(libraryQueryProvider.select((q) => q.genres));
    return PickGrid(
      title: l.filterGenre,
      icon: Icons.category_rounded,
      accent: _accent,
      picks: [
        for (final g in ref.watch(gameFilterGenresProvider))
          if (kept.contains(g) || picked.contains(g))
            Pick(
              label: l.genre(g),
              icon: genreIcon(g),
              color: constellationHue(g),
              selected: picked.contains(g),
              onTap: () => _filters(ref).toggleGenre(g),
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
    final most = ref.watch(libraryQueryProvider.select((q) => q.maxHours));
    return RefineSection(
      title: l.filterTimeLeft,
      icon: Icons.hourglass_bottom_rounded,
      accent: _accent,
      child: RefineChoices(
        children: [
          for (final h in LibraryQuery.lengths)
            RefineChip(
              label: l.filterUpTo(formatHours(h.toDouble())),
              accent: _accent,
              selected: most == h,
              onTap: () => _filters(ref).toggleMaxHours(h),
            ),
        ],
      ),
    );
  }
}

class _SortSection extends ConsumerWidget {
  const _SortSection();

  static IconData _icon(LibrarySort s) => switch (s) {
    LibrarySort.recientes => Icons.history_rounded,
    LibrarySort.titulo => Icons.sort_by_alpha_rounded,
    LibrarySort.horas => Icons.schedule_rounded,
    LibrarySort.nota => Icons.star_rounded,
    LibrarySort.corto => Icons.hourglass_bottom_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final sort = ref.watch(libraryQueryProvider.select((q) => q.sort));
    return RefineSection(
      title: l.filterSort,
      icon: Icons.sort_rounded,
      accent: _accent,
      child: RefineChoices(
        children: [
          for (final s in LibrarySort.values)
            RefineChip(
              label: l.sort(s),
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

class _OwnedSection extends ConsumerWidget {
  const _OwnedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return PickGrid(
      title: l.filterOwned,
      icon: Icons.shopping_bag_rounded,
      accent: _accent,
      picks: [
        Pick(
          label: l.filterOwnedOnly,
          icon: Icons.shopping_bag_rounded,
          color: AppColors.comprado,
          selected: ref.watch(libraryQueryProvider.select((q) => q.ownedOnly)),
          onTap: () =>
              _filters(ref)
                  .setOwnedOnly(!ref.read(libraryQueryProvider).ownedOnly),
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
    final layout = ref.watch(libraryLayoutProvider);
    return LayoutChoices(
      accent: _accent,
      grouped: ref.watch(tsukiGroupedProvider),
      onGroup: (on) => setTsukiGrouped(ref, on),
      choices: [
        for (final (x, label, icon) in [
          (
            LibraryLayout.covers,
            l.libraryLayoutCovers,
            Icons.grid_view_rounded,
          ),
          (
            LibraryLayout.spines,
            l.libraryLayoutSpines,
            Icons.view_week_rounded,
          ),
          (LibraryLayout.list, l.libraryLayoutList, Icons.view_agenda_rounded),
        ])
          RefineChip(
            label: label,
            icon: icon,
            accent: _accent,
            selected: layout == x,
            onTap: () => setLibraryLayout(ref, x),
          ),
      ],
    );
  }
}

/// How the library is laid out, all together: covers, spines or a list, and
/// whether each status has its own part.
class LayoutChoices extends StatelessWidget {
  const LayoutChoices({
    super.key,
    required this.accent,
    required this.choices,
    required this.grouped,
    required this.onGroup,
  });

  final Color accent;
  final List<RefineChip> choices;
  final bool grouped;
  final ValueChanged<bool> onGroup;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return RefineSection(
      title: l.libraryLayoutSection,
      icon: Icons.view_quilt_rounded,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RefineChoices(children: choices),
          const SizedBox(height: AppSpacing.md),
          RefineChecks(
            children: [
              RefineCheck(
                label: l.libraryGroupByStatus,
                icon: Icons.segment_rounded,
                accent: accent,
                checked: grouped,
                onTap: () => onGroup(!grouped),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
