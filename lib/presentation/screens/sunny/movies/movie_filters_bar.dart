import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie_filters.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/glass/glass_controls.dart';
import '../../search/search_filters.dart'
    show FilterChoice, FilterChoices, eraName;
import 'movie_visuals.dart';

/// Sunny's Buscar filters, under the kinds: genre, when it came out, the
/// order, the least rating and where it streams. With or without words.
class MovieFilterBar extends ConsumerWidget {
  const MovieFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(movieFiltersProvider);
    final genre = ref.watch(movieFeedProvider.select((x) => x.genre));
    final words = ref.watch(movieSearchQueryProvider).isNotEmpty;
    final on = f.count + (genre == null ? 0 : 1);
    // All in sight, in as many rows as they need.
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        GlassChip(
          icon: Icons.theaters_rounded,
          label: genre == null ? l.filterGenre : movieGenreName(l, genre),
          selected: genre != null,
          color: SunnyColors.sol,
          onTap: () => _sheet(context, const _GenreChoices()),
        ),
        GlassChip(
          icon: Icons.history_toggle_off_rounded,
          label: f.era == null ? l.filterEra : movieEraName(l, f.era!),
          selected: f.era != null,
          color: SunnyColors.alba,
          onTap: () => _sheet(context, const _EraChoices()),
        ),
        GlassChip(
          icon: Icons.sort_rounded,
          label: f.sort == null ? l.filterSort : movieSortName(l, f.sort!),
          selected: f.sort != null,
          color: SunnyColors.alba,
          onTap: () => _sheet(context, _SortChoices(words: words)),
        ),
        GlassChip(
          icon: Icons.star_rounded,
          label: f.minRating == null
              ? l.filterRating
              : l.ratingAtLeast(f.minRating!),
          selected: f.minRating != null,
          color: SunnyColors.sol,
          onTap: () => _sheet(context, const _RatingChoices()),
        ),
        GlassChip(
          icon: Icons.live_tv_rounded,
          label: f.streamer?.name ?? l.filterStreaming,
          selected: f.streamer != null,
          color: SunnyColors.alba,
          onTap: () => _sheet(context, const _StreamerChoices()),
        ),
        if (on > 1)
          GlassChip(
            icon: Icons.filter_alt_off_rounded,
            label: l.filtersClear,
            selected: false,
            color: AppColors.lunaDim,
            onTap: () => clearMovieFilters(ref),
          ),
      ],
    );
  }

  static Future<void> _sheet(BuildContext context, Widget child) =>
      showGlassSheet<void>(context, builder: (_) => child);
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

const _any = Icon(Icons.all_inclusive_rounded, size: 20);

class _GenreChoices extends ConsumerWidget {
  const _GenreChoices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final picked = ref.watch(movieFeedProvider.select((x) => x.genre));
    final series = ref.watch(movieSearchKindProvider) == SearchKind.series;
    void pick(String? g) {
      ref.read(movieExploreGenreProvider.notifier).set(g);
      Navigator.pop(context);
    }

    return FilterChoices(
      title: l.filterGenre,
      accent: SunnyColors.sol,
      options: [
        FilterChoice(
          leading: _any,
          label: l.filterAny,
          selected: picked == null,
          onTap: () => pick(null),
        ),
        for (final g in MovieGenres.explore)
          if (!series || MovieGenres.series.contains(g))
            FilterChoice(
              leading: const Icon(Icons.theaters_rounded, size: 18),
              label: movieGenreName(l, g),
              selected: picked == g,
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
    final f = ref.watch(movieFiltersProvider);
    void pick(GameEra? e) {
      ref
          .read(movieFiltersProvider.notifier)
          .set(f.copyWith(era: e, clearEra: e == null));
      Navigator.pop(context);
    }

    return FilterChoices(
      title: l.filterEra,
      accent: SunnyColors.sol,
      options: [
        FilterChoice(
          leading: _any,
          label: l.filterAny,
          selected: f.era == null,
          onTap: () => pick(null),
        ),
        for (final e in GameEra.values)
          FilterChoice(
            leading: Icon(
              e == GameEra.upcoming
                  ? Icons.upcoming_rounded
                  : Icons.calendar_month_rounded,
              size: 18,
            ),
            label: movieEraName(l, e),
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
    final f = ref.watch(movieFiltersProvider);
    final natural = words ? GameSort.relevance : GameSort.popular;
    void pick(GameSort s) {
      // The natural order is no filter at all.
      ref
          .read(movieFiltersProvider.notifier)
          .set(f.copyWith(sort: s, clearSort: s == natural));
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
      accent: SunnyColors.sol,
      options: [
        for (final s in GameSort.values)
          if (s != GameSort.relevance || words)
            FilterChoice(
              leading: Icon(icon(s), size: 18),
              label: movieSortName(l, s),
              selected: (f.sort ?? natural) == s,
              onTap: () => pick(s),
            ),
      ],
    );
  }
}

class _RatingChoices extends ConsumerWidget {
  const _RatingChoices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(movieFiltersProvider);
    void pick(int? n) {
      ref
          .read(movieFiltersProvider.notifier)
          .set(f.copyWith(minRating: n, clearRating: n == null));
      Navigator.pop(context);
    }

    return FilterChoices(
      title: l.filterRating,
      accent: SunnyColors.sol,
      options: [
        FilterChoice(
          leading: _any,
          label: l.filterAny,
          selected: f.minRating == null,
          onTap: () => pick(null),
        ),
        for (final n in MovieFilters.ratings)
          FilterChoice(
            leading: const Icon(Icons.star_rounded, size: 18),
            label: l.ratingAtLeast(n),
            selected: f.minRating == n,
            onTap: () => pick(n),
          ),
      ],
    );
  }
}

/// The services in the phone's country, with their logos.
class _StreamerChoices extends ConsumerWidget {
  const _StreamerChoices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final f = ref.watch(movieFiltersProvider);
    final streamers = ref.watch(movieStreamersProvider);
    void pick(Streamer? s) {
      ref
          .read(movieFiltersProvider.notifier)
          .set(f.copyWith(streamer: s, clearStreamer: s == null));
      Navigator.pop(context);
    }

    final list = streamers.value ?? const <Streamer>[];
    return FilterChoices(
      title: l.filterStreaming,
      accent: SunnyColors.sol,
      options: [
        FilterChoice(
          leading: _any,
          label: l.filterAny,
          selected: f.streamer == null,
          onTap: () => pick(null),
        ),
        for (final s in list)
          FilterChoice(
            leading: _StreamerLogo(streamer: s),
            label: s.name,
            selected: f.streamer == s,
            onTap: () => pick(s),
          ),
        if (streamers.isLoading)
          const FilterChoice(
            leading: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            label: '…',
            selected: false,
            onTap: _nothing,
          )
        else if (streamers.hasError || list.isEmpty)
          FilterChoice(
            leading: const Icon(Icons.cloud_off_rounded, size: 18),
            label: l.streamersFailed,
            selected: false,
            onTap: () => ref.invalidate(movieStreamersProvider),
          ),
      ],
    );
  }
}

void _nothing() {}

class _StreamerLogo extends StatelessWidget {
  const _StreamerLogo({required this.streamer});
  final Streamer streamer;

  @override
  Widget build(BuildContext context) {
    final url = MovieResult.image(streamer.logo, 'w92');
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox.square(
        dimension: 24,
        child: url == null
            ? ColoredBox(
                color: SunnyColors.arrebol,
                child: Center(
                  child: Text(
                    streamer.name.characters.first,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            : CachedNetworkImage(
                imageUrl: url,
                memCacheWidth: 72,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) =>
                    const ColoredBox(color: SunnyColors.arrebol),
              ),
      ),
    );
  }
}
