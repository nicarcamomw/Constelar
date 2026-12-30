import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../state/live_watch.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../state/movie_providers.dart';
import '../../../widgets/search/corrected_line.dart';
import '../../../widgets/search/intent_line.dart';
import '../../../state/own_first_providers.dart';
import '../../../state/search_history_providers.dart' show SeenTitle;
import '../../../state/my_streamers_providers.dart';
import '../../../state/search_doors_providers.dart';
import '../../../widgets/search/doors.dart';
import '../../../widgets/sky/sun_orbits.dart' show orbitHue;
import 'movie_visuals.dart' show movieGenreIcon;
import 'my_streamers.dart' show StreamerLogo;
import '../../../widgets/search/nothing_found.dart';
import '../../../widgets/search/own_found.dart';
import '../../../widgets/search/people_found.dart';
import '../../../widgets/search/recent_panel.dart';
import '../../../widgets/search/stuck_field.dart';
import '../../../../domain/sunny/people_search.dart' show peopleNamed;
import '../../../widgets/season/festivity_glyph.dart' show festivityName;
import '../../../state/season_providers.dart';
import '../../../state/ambiente_providers.dart' show ambienteActionsProvider;
import '../../../state/search_providers.dart' show searchTextProvider;
import '../../search/search_screen.dart' show gameIntentLabel;
import '../../../widgets/glass/glass_controls.dart';
import '../../../widgets/search/refine.dart';
import '../../../../domain/ambiente/ambiente.dart';
import '../../../widgets/search/history_sheet.dart';
import 'movie_filters_bar.dart';
import 'movie_grid.dart';
import 'movie_hero_card.dart';
import '../../../widgets/search/search_header.dart';
import '../../../widgets/search/search_trouble_notice.dart';
import '../../../widgets/sliver_fade.dart' show SliverFadeIn;
import '../../../../domain/logic/own_first.dart' show answers;
import '../../../../domain/logic/search_intent.dart';
import '../../../../domain/sunny/movie_filters.dart'
    show GameEra, MovieFilters, Streamer;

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
  final _field = GlobalKey();

  /// Something else is shown, or about to be: from its start, however far
  /// down the last was.
  void _bringUp() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) StuckField.bringUp(_field);
  });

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
    // Words set from elsewhere (a correction tapped): into the field.
    ref.listen(movieSearchTextProvider, (_, t) {
      if (_controller.text == t) return;
      _controller.value = TextEditingValue(
        text: t,
        selection: TextSelection.collapsed(offset: t.length),
      );
    });
    // Not the text itself: a letter typed rebuilds the screen only when
    // it changes what shows (the clear button).
    final empty = ref.watch(
      movieSearchTextProvider.select((t) => t.trim().isEmpty),
    );
    final kind = ref.watch(movieSearchKindProvider);
    final people = kind == SearchKind.people;
    // The searches made, for the history.
    final recentAll =
        ref.watchLive(movieRecentSearchesProvider).value ?? const <String>[];
    final top = MediaQuery.paddingOf(context).top;
    ref.listen(searchFocusProvider, (_, asked) {
      if (asked.$2 == Ambiente.sunny) _focus.requestFocus();
    });
    ref.listen(movieFeedProvider, (was, now) {
      if (was != now) _bringUp();
    });
    // People are searched by the words alone.
    ref.listen(movieSearchQueryProvider, (_, _) => _bringUp());

    return CustomScrollView(
      // Its own place kept: back from the other ambiente, it's where it
      // was left.
      key: const PageStorageKey('sunny:buscar'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            top + AppSpacing.lg,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          sliver: SliverToBoxAdapter(
            child: SearchHeader(title: l.navSearch, focus: _focus),
          ),
        ),
        // The filters and the history beside the field, as in Tsuki; under
        // it the kinds, all across: the one picked opens to its whole name.
        StuckField(
          key: _field,
          child: FieldWithFilters(
            trailing: [
              // People aren't filtered: it folds away, the field opening.
              FoldingSquare(
                show: !people,
                child: const MovieFilterBar(square: true),
              ),
              SearchSquare(
                icon: Icons.history_rounded,
                label: l.searchHistoryTitle,
                accent: SunnyColors.sol,
                onTap: () => showSearchHistory(
                  context,
                  ambiente: Ambiente.sunny,
                  accent: SunnyColors.sol,
                  queries: recentAll,
                  onQuery: _pick,
                  onForgetQueries: () => forgetMovieSearches(ref),
                  onOpen: (t) => _openSeen(context, t),
                ),
              ),
            ],
            field: GlassTextField(
              controller: _controller,
              focusNode: _focus,
              hint: switch (kind) {
                SearchKind.all => l.movieName,
                SearchKind.movies => l.movieNameMovie,
                SearchKind.series => l.movieNameSeries,
                SearchKind.people => l.moviePersonHint,
              },
              icon: switch (kind) {
                SearchKind.all => Icons.local_movies_rounded,
                SearchKind.movies => Icons.movie_rounded,
                SearchKind.series => Icons.live_tv_rounded,
                SearchKind.people => Icons.person_search_rounded,
              },
              glow: SunnyColors.sol,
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
                        ref.read(movieSearchTextProvider.notifier).setNow('');
                        // Cleared to type something else.
                        _focus.requestFocus();
                      },
                    ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                KindSwitch<SearchKind>(
                  accent: SunnyColors.sol,
                  value: kind,
                  onChanged: ref.read(movieSearchKindProvider.notifier).set,
                  items: [
                    KindItem(
                      SearchKind.all,
                      l.movieKindAll,
                      Icons.auto_awesome_mosaic_rounded,
                    ),
                    KindItem(
                      SearchKind.movies,
                      l.movieKindMovies,
                      Icons.movie_rounded,
                    ),
                    KindItem(
                      SearchKind.series,
                      l.movieKindSeries,
                      Icons.live_tv_rounded,
                    ),
                    KindItem(
                      SearchKind.people,
                      l.movieKindPeople,
                      Icons.person_rounded,
                    ),
                  ],
                ),
                // Only the filters that are on, to take off; nothing if none.
                MovieFilterBar(away: people),
                RecentPanel(
                  ambiente: Ambiente.sunny,
                  accent: SunnyColors.sol,
                  focus: _focus,
                  empty: empty,
                  queries: recentAll,
                  onQuery: _pick,
                  onOpen: (t) => _openSeen(context, t),
                  onShown: _bringUp,
                ),
                const OwnFound(Ambiente.sunny),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
        if (people) const _PeopleResults() else const _Titles(),
      ],
    );
  }

  void _openSeen(BuildContext context, SeenTitle t) =>
      context.push('/pelicula/${Uri.encodeComponent(t.id)}');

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

/// This week's, and over it a search (or a genre, or filters) once its
/// first page has come.
///
/// This week's stays built under a search, out of sight (no room, no
/// ticking, no heroes), and hiding or showing it builds nothing in it: the
/// field cleared, it's simply there again, not made anew in one frame.
/// While the search's first page comes, it stays in view, dimmed.
class _Titles extends ConsumerStatefulWidget {
  const _Titles();

  @override
  ConsumerState<_Titles> createState() => _TitlesState();
}

class _TitlesState extends ConsumerState<_Titles> {
  MovieFeed? _weekFeed;

  /// Where this week's begins, under the doors.
  final _list = GlobalKey();
  Widget? _week;

  /// The search has shown something since it began: from then on it stays
  /// over this week's (another kind picked brings its own list over it).
  var _found = false;

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(movieFeedProvider);
    final week = (
      query: '',
      genre: null,
      // The kind picked: words that ask for another don't change this.
      series: ref.watch(movieSearchKindProvider).onlySeries,
      filters: const MovieFilters(),
    );
    final browsing =
        feed.query.isNotEmpty || feed.genre != null || !feed.filters.isEmpty;
    if (_week == null || _weekFeed != week) {
      _weekFeed = week;
      _week = _TitleResults(only: week, list: _list);
    }
    if (!browsing) {
      _found = false;
    } else if (!_found) {
      _found = ref.watchLive(
        movieFeedPagesProvider(feed)
            .select((p) => p.items.isNotEmpty || p.error != null || p.done),
      );
    }
    final over = browsing && _found;
    goToSearchList(ref, Ambiente.sunny, _list, there: !browsing);
    return SliverMainAxisGroup(
      slivers: [
        SliverOffstage(
          key: const ValueKey(#week),
          offstage: over,
          sliver: TickerMode(
            enabled: !over,
            child: HeroMode(
              enabled: !over,
              child: SliverFadeIn(
                dim: browsing && !over,
                away: over,
                // Over the list it takes the place of: never from empty.
                from: 0.3,
                sliver: _week!,
              ),
            ),
          ),
        ),
        if (browsing)
          SliverOffstage(
            key: const ValueKey(#found),
            offstage: !over,
            sliver: TickerMode(
              enabled: over,
              child: HeroMode(
                enabled: over,
                child: SliverFadeIn(
                  away: !over,
                  from: 0.3,
                  sliver: const _TitleResults(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Movies and series: a search, a genre or this week's ([only]; by
/// default what Buscar asks for), page by page.
class _TitleResults extends ConsumerWidget {
  const _TitleResults({this.only, this.list});

  /// Its first line's, to go to it.
  final GlobalKey? list;

  final MovieFeed? only;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final feed = only ?? ref.watch<MovieFeed>(movieFeedProvider);
    final paged = ref.watchLive(movieFeedPagesProvider(feed));
    final notifier = ref.read(movieFeedPagesProvider(feed).notifier);
    final hide = ref.watchLive(searchHideOwnedProvider);
    // Only hiding what's kept needs the whole cinema: else a change to any
    // title kept (an episode marked, a sync) would build the grid again.
    final owned = hide ? ref.watchLive(ownedMovieProvider) : null;
    final query = feed.query;
    final genre = feed.genre;
    // The filters picked (the words may have brought more of their own).
    final picked =
        only == null &&
        (ref.watch(movieFiltersProvider.select((f) => !f.isEmpty)) ||
            ref.watch(moviePickedGenreProvider) != null);
    final intent = only == null ? ref.watch(movieIntentProvider) : null;
    final streamer = intent == null
        ? null
        : ref.watch(movieIntentStreamerProvider);
    final elsewhere = only == null
        ? ref.watch(movieIntentElsewhereProvider)
        : null;
    final typed = ref.watch(movieSearchQueryProvider);
    // Asked for by what floats over the tiles, too: by then new answers may
    // have taken them away.
    void remember() {
      if (!context.mounted) return;
      rememberMovieSearch(ref, ref.read(movieSearchTextProvider));
    }

    // Only titles here, always first: people have their own kind.
    return PagedGrid<MovieResult>(
      paged: paged,
      label: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (only != null) ...[const _FestiveWay(), const _Doors()],
          // Everything searched: whoever goes by those words, too.
          if (only == null)
            PeopleFound(
              people: query.isEmpty || feed.series != null
                  ? const []
                  : paged.started
                  ? peopleNamed(paged.corrected ?? query, paged.people)
                  : paged.error != null
                  ? const []
                  : null,
              onOpen: (p) {
                remember();
                context.push('/persona/${p.id}', extra: p);
              },
              onAll: () => ref
                  .read(movieSearchKindProvider.notifier)
                  .set(SearchKind.people),
            ),
          SectionLabel(
            key: list,
            query.isNotEmpty
                ? l.searchResults
                : intent != null
                ? l.searchExploring
                : feed.filters.isEmpty && genre != null
                ? movieGenreName(l, genre)
                : feed.filtered || genre != null
                ? l.searchExploring
                : l.movieTrending,
            trailing: picked
                ? _LabelButton(
                    label:
                        intent == null && genre != null && feed.filters.isEmpty
                        ? l.movieExploreClear
                        : l.filtersClear,
                    onTap: () => clearMovieFilters(ref),
                  )
                : null,
          ),
          // Mistyped: what was searched instead, a tap from the field.
          if (paged.corrected case final c? when query.isNotEmpty)
            CorrectedLine(
              corrected: c,
              accent: SunnyColors.sol,
              onTap: () => ref.read(movieSearchTextProvider.notifier).setNow(c),
            ),
          if (elsewhere != null)
            IntentLine.elsewhere(
              what: gameIntentLabel(l, elsewhere),
              world: Ambiente.tsuki,
              festivity: elsewhere.festivity,
              accent: AppColors.seron,
              onTap: () => _inTsuki(ref, typed),
            ),
          if (intent != null)
            if (query.isEmpty)
              IntentLine.understood(
                what: movieIntentLabel(l, intent, streamer?.name),
                query: typed,
                festivity: intent.festivity,
                accent: SunnyColors.sol,
                onTap: () => ref.read(movieAsTypedProvider.notifier).set(typed),
              )
            else
              IntentLine.maybe(
                what: movieIntentLabel(l, intent, streamer?.name),
                festivity: intent.festivity,
                accent: SunnyColors.sol,
                onTap: () => _show(ref, intent, streamer),
              ),
        ],
      ),
      keyOf: (r) => '${r.isSeries}:${r.id}',
      tile: (context, r) => MovieTile(result: r, onOpen: remember),
      // The one asked for by its name, apart from the rest: unless it's
      // theirs, and already the first thing above.
      words: query,
      leads: (r) =>
          query.isNotEmpty &&
          answers(paged.corrected ?? query, [r.title, ?r.originalTitle]) &&
          !ref
              .read(ownMoviesFoundProvider)
              .contains(ref.read(ownedMovieProvider)(r)?.id),
      lead: (context, r) => MovieHeroCard(r, onOpen: remember),
      visible: owned == null ? null : (r) => owned(r) == null,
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
      noMatch: feed.filtered || (intent != null && query.isEmpty)
          ? _NoMatch(query: query, filtered: true, clear: picked)
          : query.isEmpty
          ? null
          : _NoMatch(query: query),
    );
  }
}

/// The same words, looked for in Tsuki.
void _inTsuki(WidgetRef ref, String query) {
  ref.read(movieSearchTextProvider.notifier).setNow('');
  ref.read(searchTextProvider.notifier).lookFor(query);
  ref.read(ambienteActionsProvider).switchTo(Ambiente.tsuki);
}

String movieIntentLabel(AppLocalizations l, SearchIntent i, String? service) =>
    intentLabel(
      l,
      i,
      kind: switch (i.series) {
        true => l.movieKindSeries,
        false => l.movieKindMovies,
        null => null,
      },
      genre: (g) => movieGenreName(l, g),
      era: (e) => movieEraName(l, e),
      sort: (s) => movieSortName(l, s),
      places: [?service],
    );

/// What the words might mean, as filters, with nothing typed.
void _show(WidgetRef ref, SearchIntent i, Streamer? streamer) {
  final on = ref.read(movieFiltersProvider);
  ref.read(movieSearchTextProvider.notifier).setNow('');
  if (i.series case final series?) {
    ref
        .read(movieSearchKindProvider.notifier)
        .set(series ? SearchKind.series : SearchKind.movies);
  }
  if (i.genre case final g?) {
    ref.read(movieExploreGenreProvider.notifier).set(g);
  }
  ref.read(movieFiltersProvider.notifier).set(movieFiltersOf(i, streamer, on));
}

/// With nothing typed: ways into the catalog, of the kind picked, over this
/// week's.
class _Doors extends ConsumerWidget {
  const _Doors();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final genres = ref.watch(movieDoorGenresProvider);
    final mine = ref.watch(myStreamersProvider);
    // The Controller's services, or the country's biggest.
    final places = mine.isNotEmpty
        ? mine
        : (ref.watch(movieStreamersProvider).value ?? const <Streamer>[])
              .take(6)
              .toList();
    void go(MovieFilters filters) {
      FocusManager.instance.primaryFocus?.unfocus();
      ref.read(movieFiltersProvider.notifier).set(filters);
    }

    return DoorSections(
      children: [
        DoorGrid(
          title: l.searchGenres,
          accent: SunnyColors.alba,
          doors: [
            for (final g in genres)
              Door(
                label: movieGenreName(l, g),
                icon: movieGenreIcon(g),
                color: orbitHue(g),
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  ref.read(movieExploreGenreProvider.notifier).set(g);
                },
              ),
          ],
        ),
        DoorRow(
          title: l.searchEras,
          doors: [
            for (final (i, e) in GameEra.values.indexed)
              Door(
                label: movieEraName(l, e),
                icon: e == GameEra.upcoming ? Icons.upcoming_rounded : null,
                color: Color.lerp(
                  SunnyColors.sol,
                  SunnyColors.alba,
                  i / (GameEra.values.length - 1),
                )!,
                onTap: () => go(MovieFilters(era: e)),
              ),
          ],
        ),
        if (places.isNotEmpty)
          DoorRow(
            title: mine.isEmpty ? l.filterStreaming : l.myStreamersTitle,
            doors: [
              for (final s in places)
                Door(
                  label: s.name,
                  mark: StreamerLogo(streamer: s),
                  color: SunnyColors.solDeep,
                  onTap: () => go(MovieFilters(streamers: {s})),
                ),
            ],
          ),
      ],
    );
  }
}

/// While a festivity lasts, a way straight to its films.
class _FestiveWay extends ConsumerWidget {
  const _FestiveWay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(festivityProvider);
    if (f == null) return const SizedBox.shrink();
    final l = context.l;
    return FestivityLine(
      festivity: f,
      title: l.exploreWatchOn(festivityName(l, f)),
      accent: SunnyColors.sol,
      onTap: () => ref
          .read(movieFiltersProvider.notifier)
          .set(MovieFilters(festivity: f)),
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
      titled: true,
      label: SectionLabel(
        query.isEmpty ? l.moviePeoplePopular : l.searchResults,
      ),
      keyOf: (p) => 'p:${p.id}',
      rowHeight: kPersonRowHeight,
      tile: (context, p) => PersonTile(
        person: p,
        onOpen: () =>
            rememberMovieSearch(ref, ref.read(movieSearchTextProvider)),
      ),
      onMore: notifier.more,
      onRetry: notifier.retry,
      error: (e) => _SearchError(error: e, onRetry: notifier.retry),
      noMatch: query.isEmpty
          ? null
          : NothingFound(
              text: l.personNoMatch(query),
              accent: SunnyColors.sol,
              ways: [
                (
                  icon: Icons.local_movies_rounded,
                  label: l.searchAsTitle,
                  onTap: () => ref
                      .read(movieSearchKindProvider.notifier)
                      .set(SearchKind.all),
                ),
              ],
            ),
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

class _NoMatch extends ConsumerWidget {
  const _NoMatch({
    required this.query,
    this.filtered = false,
    this.clear = false,
  });
  final String query;

  /// Filters are on: maybe they're what leaves nothing.
  final bool filtered;

  /// Some of them were picked, and can be taken off here.
  final bool clear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final kind = ref.watch(movieSearchKindProvider);
    final kinds = ref.read(movieSearchKindProvider.notifier);
    return NothingFound(
      text: filtered ? l.searchNothingFiltered : l.movieNoMatch(query),
      accent: SunnyColors.sol,
      ways: [
        if (clear)
          (
            icon: Icons.filter_alt_off_rounded,
            label: l.filtersClear,
            onTap: () => clearMovieFilters(ref),
          ),
        if (query.isNotEmpty) ...[
          if (kind != SearchKind.all)
            (
              icon: Icons.auto_awesome_mosaic_rounded,
              label: l.searchInAll,
              onTap: () => kinds.set(SearchKind.all),
            ),
          (
            icon: Icons.person_search_rounded,
            label: l.searchAsPerson,
            onTap: () => kinds.set(SearchKind.people),
          ),
          (
            icon: Icons.sports_esports_rounded,
            label: l.searchInWorld('Tsuki'),
            onTap: () => _inTsuki(ref, query),
          ),
        ],
      ],
    );
  }
}

class _SearchError extends StatelessWidget {
  const _SearchError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => SearchTroubleNotice(
    error: error,
    onRetry: onRetry,
    accent: SunnyColors.sol,
    unreachable: context.l.movieSearchUnreachable,
    notConnectedBody: context.l.movieSearchNotConnectedBody,
  );
}
