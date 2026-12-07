import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../data/remote/movie_search_service.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/glass/glass_controls.dart';
import 'movie_filters_bar.dart';
import 'movie_grid.dart';
import 'movie_sheets.dart';
import 'movie_visuals.dart';

export 'movie_grid.dart' show MovieTile;

/// Buscar in Sunny: any movie, series or person in TMDB, one tap from the
/// library.
class MovieSearchScreen extends ConsumerStatefulWidget {
  const MovieSearchScreen({super.key});

  @override
  ConsumerState<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends ConsumerState<MovieSearchScreen> {
  late final TextEditingController _controller;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(movieSearchTextProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    // Not the text itself: a letter typed rebuilds the screen only when
    // it changes what shows (recents, the clear button).
    final typing = ref.watch(
      movieSearchTextProvider.select((t) => t.trim().length >= 2),
    );
    final empty = ref.watch(
      movieSearchTextProvider.select((t) => t.trim().isEmpty),
    );
    final kind = ref.watch(movieSearchKindProvider);
    final people = kind == SearchKind.people;
    // With filters on, the genre row is in the filters already.
    final filtered = !ref.watch(movieFiltersProvider.select((f) => f.isEmpty));
    final recent = typing
        ? const <String>[]
        : ref.watch(movieRecentSearchesProvider).value ?? const <String>[];
    final top = MediaQuery.paddingOf(context).top;
    ref.listen(searchFocusProvider, (_, _) => _focus.requestFocus());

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
                Text(
                  l.navSearch,
                  style: AppFonts.display(size: AppFontSize.display),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l.movieSearchSubtitle,
                  style: AppFonts.ui(color: AppColors.lunaDim),
                ),
                const SizedBox(height: AppSpacing.lg),
                GlassTextField(
                  controller: _controller,
                  focusNode: _focus,
                  hint: people ? l.moviePersonHint : l.movieName,
                  icon: people
                      ? Icons.person_search_rounded
                      : Icons.local_movies_rounded,
                  textInputAction: TextInputAction.search,
                  textCapitalization: people
                      ? TextCapitalization.words
                      : TextCapitalization.none,
                  onChanged: ref.read(movieSearchTextProvider.notifier).set,
                  onSubmitted: (q) {
                    // Enter searches now, without the typing pause.
                    ref.read(movieSearchTextProvider.notifier).setNow(q);
                    rememberMovieSearch(ref, q);
                  },
                  suffix: empty
                      ? null
                      : IconButton(
                          tooltip: l.close,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.lunaFaint,
                          ),
                          onPressed: () {
                            _controller.clear();
                            ref
                                .read(movieSearchTextProvider.notifier)
                                .setNow('');
                            // Cleared to type something else.
                            _focus.requestFocus();
                          },
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [
                      for (final (k, label, icon) in [
                        (SearchKind.all, l.movieKindAll, null),
                        (SearchKind.movies, l.movieKindMovies, null),
                        (SearchKind.series, l.movieKindSeries, null),
                        (
                          SearchKind.people,
                          l.movieKindPeople,
                          Icons.person_rounded,
                        ),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: GlassChip(
                            label: label,
                            icon: icon,
                            color: SunnyColors.alba,
                            selected: kind == k,
                            onTap: () => ref
                                .read(movieSearchKindProvider.notifier)
                                .set(k),
                          ),
                        ),
                    ],
                  ),
                ),
                if (!people) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const MovieFilterBar(),
                ],
                if (recent.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _RecentSearches(recent: recent, onPick: _pick),
                ],
              ],
            ),
          ),
        ),
        if (!typing && !people && !filtered) const _ExploreGenres(),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
        if (people) const _PeopleResults() else const _TitleResults(),
      ],
    );
  }

  /// A recent search, picked: in the field and searched again.
  void _pick(String query) {
    _controller.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    ref.read(movieSearchTextProvider.notifier).setNow(query);
    FocusManager.instance.primaryFocus?.unfocus();
  }
}

/// With nothing typed: a genre's most popular, one tap away.
class _ExploreGenres extends ConsumerWidget {
  const _ExploreGenres();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final picked = ref.watch(movieFeedProvider.select((f) => f.genre));
    final series = ref.watch(movieSearchKindProvider) == SearchKind.series;
    final genres = [
      for (final g in MovieGenres.explore)
        if (!series || MovieGenres.series.contains(g)) g,
    ];
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: SectionLabel(l.movieExplore),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              children: [
                for (final g in genres)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: GlassChip(
                      label: movieGenreName(l, g),
                      color: SunnyColors.sol,
                      selected: picked == g,
                      onTap: () => ref
                          .read(movieExploreGenreProvider.notifier)
                          .set(picked == g ? null : g),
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

/// Movies and series: a search, a genre or this week's, page by page.
class _TitleResults extends ConsumerWidget {
  const _TitleResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final feed = ref.watch(movieFeedProvider);
    final paged = ref.watch(movieFeedPagesProvider(feed));
    final notifier = ref.read(movieFeedPagesProvider(feed).notifier);
    final hide = ref.watch(searchHideOwnedProvider);
    final owned = ref.watch(ownedMovieProvider);
    final query = feed.query;
    final genre = feed.genre;
    void remember() =>
        rememberMovieSearch(ref, ref.read(movieSearchTextProvider));
    final people = query.isNotEmpty && feed.series == null
        ? ref.watch(movieSearchPeopleProvider(query)).value ?? const []
        : const <PersonResult>[];

    return PagedGrid<MovieResult>(
      paged: paged,
      label: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // "nolan" with movies and series together: the people first.
          if (people.isNotEmpty) ...[
            SectionLabel(l.movieKindPeople),
            PeopleStrip(people: people, onOpen: remember),
            const SizedBox(height: AppSpacing.md),
          ],
          SectionLabel(
            query.isNotEmpty
                ? l.searchResults
                : feed.filters.isEmpty && genre != null
                ? movieGenreName(l, genre)
                : feed.filtered || genre != null
                ? l.searchExploring
                : l.movieTrending,
            trailing: feed.filtered || (query.isEmpty && genre != null)
                ? _LabelButton(
                    label: genre != null && feed.filters.isEmpty
                        ? l.movieExploreClear
                        : l.filtersClear,
                    onTap: () => clearMovieFilters(ref),
                  )
                : query.isNotEmpty
                ? _LabelButton(
                    label: l.movieAddByHand,
                    onTap: () => showAddMovieSheet(context, title: query),
                  )
                : null,
          ),
        ],
      ),
      keyOf: (r) => '${r.isSeries}:${r.id}',
      tile: (context, r) => MovieTile(result: r, onOpen: remember),
      visible: hide ? (r) => owned(r) == null : null,
      note: (hidden) => hidden == 0
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                l.movieHiddenOwned(hidden),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
            ),
      onMore: notifier.more,
      onRetry: notifier.retry,
      error: (e) => _SearchError(error: e, onRetry: notifier.retry),
      noMatch: feed.filtered
          ? _NoMatch(query: query, filtered: true)
          : query.isEmpty
          ? null
          : _NoMatch(query: query),
      end: _NotHere(title: query),
    );
  }
}

/// People by name, or the popular ones, their photos as posters.
class _PeopleResults extends ConsumerWidget {
  const _PeopleResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final query = ref.watch(movieSearchQueryProvider);
    final paged = ref.watch(peopleFeedProvider(query));
    final notifier = ref.read(peopleFeedProvider(query).notifier);
    return PagedGrid<PersonResult>(
      paged: paged,
      label: SectionLabel(
        query.isEmpty ? l.moviePeoplePopular : l.searchResults,
      ),
      keyOf: (p) => 'p:${p.id}',
      tile: (context, p) => PersonTile(
        person: p,
        onOpen: () =>
            rememberMovieSearch(ref, ref.read(movieSearchTextProvider)),
      ),
      onMore: notifier.more,
      onRetry: notifier.retry,
      error: (e) => _SearchError(error: e, onRetry: notifier.retry),
      noMatch: query.isEmpty ? null : _Nothing(text: l.personNoMatch(query)),
    );
  }
}

class _LabelButton extends StatelessWidget {
  const _LabelButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      visualDensity: VisualDensity.compact,
      foregroundColor: SunnyColors.alba,
    ),
    child: Text(label, style: AppFonts.label(color: SunnyColors.alba)),
  );
}

/// At the end of the list: what's missing, by hand.
class _NotHere extends StatelessWidget {
  const _NotHere({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () =>
        showAddMovieSheet(context, title: title.isEmpty ? null : title),
    icon: const Icon(Icons.edit_rounded, size: 18, color: SunnyColors.alba),
    label: Text(
      context.l.movieNotHere,
      style: AppFonts.ui(color: SunnyColors.alba, weight: FontWeight.w600),
    ),
  );
}

/// The last searches that led somewhere: one tap searches again.
class _RecentSearches extends ConsumerWidget {
  const _RecentSearches({required this.recent, required this.onPick});

  final List<String> recent;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          l.movieRecentSearches,
          trailing: TextButton(
            onPressed: () => forgetMovieSearches(ref),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: AppColors.lunaFaint,
            ),
            child: Text(l.movieRecentClear),
          ),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final q in recent)
              GlassChip(
                label: q,
                icon: Icons.history_rounded,
                color: SunnyColors.alba,
                selected: false,
                onTap: () => onPick(q),
              ),
          ],
        ),
      ],
    );
  }
}

class _Nothing extends StatelessWidget {
  const _Nothing({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Icon(Icons.blur_on_rounded, size: 40, color: AppColors.lunaFaint),
      const SizedBox(height: AppSpacing.md),
      Text(
        text,
        textAlign: TextAlign.center,
        style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
      ),
    ],
  );
}

class _NoMatch extends ConsumerWidget {
  const _NoMatch({required this.query, this.filtered = false});
  final String query;

  /// Filters are on: maybe they're what leaves nothing.
  final bool filtered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return Column(
      children: [
        const Icon(Icons.blur_on_rounded, size: 40, color: AppColors.lunaFaint),
        const SizedBox(height: AppSpacing.md),
        Text(
          filtered ? l.searchNothingFiltered : l.movieNoMatch(query),
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (filtered)
          TextButton(
            onPressed: () => clearMovieFilters(ref),
            child: Text(
              l.filtersClear,
              style: AppFonts.ui(
                color: SunnyColors.alba,
                weight: FontWeight.w600,
              ),
            ),
          ),
        if (query.isNotEmpty)
          TextButton(
            onPressed: () => showAddMovieSheet(context, title: query),
            child: Text(
              l.movieAddByHand,
              style: AppFonts.ui(
                color: SunnyColors.alba,
                weight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _SearchError extends StatelessWidget {
  const _SearchError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final notConfigured = error is SearchNotConfigured;
    return Column(
      children: [
        Icon(
          notConfigured ? Icons.satellite_alt_rounded : Icons.cloud_off_rounded,
          size: 40,
          color: AppColors.lunaFaint,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          notConfigured ? l.searchNotConnected : l.movieSearchUnreachable,
          textAlign: TextAlign.center,
          style: AppFonts.ui(size: AppFontSize.title, color: AppColors.lunaDim),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          notConfigured
              ? l.movieSearchNotConnectedBody
              : l.searchUnreachableBody,
          textAlign: TextAlign.center,
          style: AppFonts.ui(color: AppColors.lunaFaint),
        ),
        // The technical reason, for whoever builds the app.
        if (error case SearchFailed(:final reason) when kDebugMode) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            reason.length > 80 ? '${reason.substring(0, 80)}…' : reason,
            textAlign: TextAlign.center,
            style: AppFonts.ui(
              size: AppFontSize.micro,
              color: AppColors.lunaFaint,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        TextButton(
          onPressed: notConfigured ? () => showAddMovieSheet(context) : onRetry,
          child: Text(
            notConfigured ? l.movieAddByHand : l.retry,
            style: AppFonts.ui(color: SunnyColors.sol, weight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
