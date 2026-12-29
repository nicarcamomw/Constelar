import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_filters.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/app_shell.dart' show navBarClearance, searchTab;
import '../../navigation/router.dart' show branchKeys;
import '../../state/explore_providers.dart';
import '../../state/live_watch.dart';
import '../../state/season_providers.dart';
import '../../state/movie_providers.dart'
    show
        SearchKind,
        movieExploreGenreProvider,
        movieFiltersProvider,
        movieSearchKindProvider,
        movieSearchTextProvider,
        ownedMovieProvider;
import '../../widgets/arrive.dart' show AheadOfScroll;
import '../../widgets/explore/explore_parts.dart';
import '../../widgets/net_image.dart';
import '../../widgets/search/search_header.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../sunny/movies/movie_grid.dart' show MovieTile;
import '../sunny/movies/movie_visuals.dart' show MoviePoster, movieGenreName;

/// Sunny's Explorar: what's on this week up top, then rows to wander
/// through (what goes with the time of the year, the week's movies and
/// series, the animated ones, what's coming, what streams on the Controller's services, the
/// decade's best, the classics). What's already in the library is left out.
class SunnyExploreScreen extends ConsumerStatefulWidget {
  const SunnyExploreScreen({super.key});

  static const _trending = (
    trending: true,
    series: null,
    filters: MovieFilters(),
    genre: null,
    like: null,
  );

  static const _rows = <(String, IconData, SunnyShelf)>[
    (
      'movies',
      Icons.local_movies_rounded,
      (
        trending: true,
        series: false,
        filters: MovieFilters(),
        genre: null,
        like: null,
      ),
    ),
    (
      'series',
      Icons.live_tv_rounded,
      (
        trending: true,
        series: true,
        filters: MovieFilters(),
        genre: null,
        like: null,
      ),
    ),
    (
      'cartoons',
      Icons.castle_rounded,
      (
        trending: false,
        series: false,
        filters: MovieFilters(cartoons: true),
        genre: 'animacion',
        like: null,
      ),
    ),
    (
      'upcoming',
      Icons.event_rounded,
      (
        trending: false,
        series: false,
        filters: MovieFilters(era: GameEra.upcoming, sort: GameSort.popular),
        genre: null,
        like: null,
      ),
    ),
  ];

  static const _late = <(String, IconData, SunnyShelf)>[
    (
      'cartoonsBest',
      Icons.auto_fix_high_rounded,
      (
        trending: false,
        series: false,
        filters: MovieFilters(cartoons: true, sort: GameSort.rating),
        genre: 'animacion',
        like: null,
      ),
    ),
    (
      'decade',
      Icons.auto_awesome_rounded,
      (
        trending: false,
        series: null,
        filters: MovieFilters(era: GameEra.y2020s, sort: GameSort.rating),
        genre: null,
        like: null,
      ),
    ),
    (
      'classics',
      Icons.theaters_rounded,
      (
        trending: false,
        series: null,
        filters: MovieFilters(era: GameEra.classic, sort: GameSort.rating),
        genre: null,
        like: null,
      ),
    ),
  ];

  /// How many featured cards.
  static const _featured = 6;

  static const _tileWidth = 112.0;

  @override
  ConsumerState<SunnyExploreScreen> createState() => _SunnyExploreState();
}

class _SunnyExploreState extends ConsumerState<SunnyExploreScreen>
    with ExploreAwake {
  static const _trending = SunnyExploreScreen._trending;
  static const _rows = SunnyExploreScreen._rows;
  static const _late = SunnyExploreScreen._late;
  static const _tileWidth = SunnyExploreScreen._tileWidth;

  /// A row's titles; their shapes until Explorar is first seen.
  AsyncValue<List<MovieResult>> _ask(SunnyShelf shelf) =>
      awake ? ref.watchLive(sunnyShelfProvider(shelf)) : const AsyncLoading();

  /// The whole of a row, in Buscar: its kind and filters on, nothing typed.
  void _more(SunnyShelf shelf) {
    ref.read(movieSearchTextProvider.notifier).setNow('');
    ref.read(movieExploreGenreProvider.notifier).set(shelf.genre);
    ref.read(movieSearchKindProvider.notifier).set(switch (shelf.series) {
      true => SearchKind.series,
      false => SearchKind.movies,
      null => SearchKind.all,
    });
    ref.read(movieFiltersProvider.notifier).set(shelf.filters);
    context.go('/buscar');
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => jumpTabToTop(branchKeys[searchTab].currentContext),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    final streamers = awake
        ? ref.watchLive(exploreStreamersProvider).value ?? const <Streamer>[]
        : const <Streamer>[];
    // Only what isn't in the library yet.
    final known = ref.watchLive(exploreKnownProvider).title;
    List<MovieResult> fresh(List<MovieResult>? came) => [
      for (final r in came ?? const <MovieResult>[])
        if (!known(r)) r,
    ];
    // Its own: what's like one of the most liked, and the genre most seen.
    final liked = ref.watchLive(sunnyLikedProvider);
    final genre = ref.watchLive(sunnyTopGenreProvider);
    // First, while it lasts: what goes with the time of the year.
    final festivity = ref.watchLive(festivityProvider);
    final rows = [
      if (festivity != null)
        (
          'festivity:${festivity.name}',
          FestivityGlyph(festivity, color: SunnyColors.sol),
          l.exploreWatchOn(festivityName(l, festivity)),
          (
            trending: false,
            series: null,
            filters: MovieFilters(festivity: festivity),
            genre: null,
            like: null,
          ),
        ),
      for (final (id, icon, shelf) in _rows) ...[
        (id, ExploreIcon(icon, color: SunnyColors.sol), _title(l, id), shelf),
        if (id == 'series' && liked != null)
          (
            'liked:${liked.tmdbId}',
            ExploreIcon(Icons.favorite_rounded, color: SunnyColors.sol),
            l.exploreBecause(liked.title),
            (
              trending: false,
              series: liked.series,
              filters: const MovieFilters(),
              genre: null,
              like: liked.tmdbId,
            ),
          ),
      ],
      for (final s in streamers)
        (
          'streamer:${s.id}',
          _Logo(s),
          l.exploreOn(s.name),
          (
            trending: false,
            series: null,
            filters: MovieFilters(streamers: {s}),
            genre: null,
            like: null,
          ),
        ),
      if (genre != null)
        (
          'genre:$genre',
          ExploreIcon(Icons.local_activity_rounded, color: SunnyColors.sol),
          l.exploreBestOf(movieGenreName(l, genre)),
          (
            trending: false,
            series: null,
            filters: const MovieFilters(sort: GameSort.rating),
            genre: genre,
            like: null,
          ),
        ),
      for (final (id, icon, shelf) in _late)
        (id, ExploreIcon(icon, color: SunnyColors.sol), _title(l, id), shelf),
    ];
    final hero = _ask(_trending);
    final week = (
      waiting: hero.isLoading && !hero.hasValue,
      items: fresh(hero.value),
    );
    final asked = [for (final r in rows) _ask(r.$4)];
    // Nothing came at all (offline, the backend asleep): one notice, not
    // a screen of empty rows.
    final failed = [hero, ...asked].every((a) => a.hasError && !a.isLoading);
    // A poster flies to its ficha from one row only: the same title in a
    // later row opens without the flight (two would share its tag).
    final flown = <String>{};
    final shelves = <Widget>[];
    for (final (i, (id, lead, title, shelf)) in rows.indexed) {
      final a = asked[i];
      final waiting = a.isLoading && !a.hasValue;
      final items = fresh(a.value);
      // A row that failed or came empty is left out.
      final none = !waiting && items.isEmpty;
      final flies = [
        for (final r in items) flown.add(Movie.idFor(r.id, series: r.isSeries)),
      ];
      shelves.add(
        keep(
          id,
          [waiting, items, flies, title],
          () => ExploreRow(
            key: ValueKey(id),
            shelf: none
                ? null
                : ExploreShelf(
                    storageKey: 'sunny:explorar:$id',
                    // A "Porque te gustó" row is whole as it is.
                    onMore: waiting || shelf.like != null
                        ? null
                        : () => _more(shelf),
                    moreLabel: l.movieShelfSeeAll,
                    accent: SunnyColors.sol,
                    title: title,
                    lead: lead,
                    count: waiting ? null : items.length,
                    tileWidth: _tileWidth,
                    pictureHeight: _tileWidth * 3 / 2,
                    itemBuilder: (context, k) => HeroMode(
                      enabled: flies[k],
                      child: MovieTile(result: items[k]),
                    ),
                  ),
          ),
        ),
      );
    }

    // The rows below are built ahead, a stretch per quiet frame once
    // the page is in: scrolled to, a row is there, not made on the
    // frames of the scroll. Made out here, so growing the reach
    // rebuilds none of them.
    final slivers = <Widget>[
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          top + AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        sliver: SliverToBoxAdapter(child: SearchHeader(title: l.navExplore)),
      ),
      if (failed)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverToBoxAdapter(
            child: SearchTroubleNotice(
              error: hero.error!,
              onRetry: () {
                ref.invalidate(sunnyShelfProvider);
                ref.invalidate(exploreStreamersProvider);
              },
              accent: SunnyColors.sol,
              unreachable: l.movieSearchUnreachable,
              notConnectedBody: l.movieSearchNotConnectedBody,
            ),
          ),
        )
      else ...[
        SliverToBoxAdapter(
          child: keep(#featured, [
            week.waiting,
            week.items,
          ], () => _Featured(week.items, waiting: week.waiting)),
        ),
        // Laid out as they scroll near, not all on the first frame.
        SliverList.list(children: shelves),
      ],
      SliverToBoxAdapter(child: SizedBox(height: navBarClearance(context))),
    ];
    return AheadOfScroll(
      reach: 2000,
      builder: (context, ahead) => CustomScrollView(
        key: const PageStorageKey('sunny:explorar'),
        scrollCacheExtent: ahead,
        slivers: slivers,
      ),
    );
  }

  static String _title(AppLocalizations l, String id) => switch (id) {
    'movies' => l.exploreMoviesNow,
    'series' => l.exploreSeriesNow,
    'cartoons' => l.exploreCartoons,
    'cartoonsBest' => l.exploreCartoonsBest,
    'upcoming' => l.exploreUpcomingMovies,
    'decade' => l.exploreDecadeBest,
    _ => l.exploreClassics,
  };
}

/// This week's titles with a wide picture, as featured cards.
class _Featured extends ConsumerWidget {
  const _Featured(this.trending, {required this.waiting});
  final List<MovieResult> trending;

  /// Still coming: their shape meanwhile.
  final bool waiting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final items = [
      for (final r in trending)
        if (r.backdrop != null) r,
    ].take(SunnyExploreScreen._featured).toList();
    if (!waiting && items.isEmpty) return const SizedBox.shrink();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final width = MediaQuery.sizeOf(context).width * 0.88;
    return ExploreHero(
      count: waiting ? null : items.length,
      accent: SunnyColors.sol,
      itemBuilder: (context, i) {
        final r = items[i];
        final rating = r.rating;
        final kind = r.isSeries ? l.movieSeriesBadge : l.movieMovieBadge;
        return ExploreHeroCard(
          art: MovieResult.image(
            r.backdrop,
            MovieResult.backdropSize(width * dpr),
          ),
          cover: MoviePoster(
            url: MovieResult.image(r.poster, 'w185'),
            title: r.title,
            width: 58,
          ),
          title: r.title,
          semantics: [
            r.title,
            kind,
            if (r.year != null) '${r.year}',
            if (rating != null && rating > 0) 'TMDB ${formatPercent(rating)}',
          ].join(', '),
          meta: [
            ExploreMeta(
              kind,
              icon: r.isSeries ? Icons.live_tv_rounded : Icons.movie_rounded,
            ),
            if (releaseLine(r.year, r.releaseDate) case final line?)
              ExploreMeta(line),
            if (rating != null && rating > 0)
              ExploreMeta(
                formatPercent(rating),
                icon: Icons.star_rounded,
                color: SunnyColors.sol,
              ),
          ],
          colors: const [SunnyColors.arrebol, SunnyColors.ocaso],
          onTap: () {
            final owned = ref.read(ownedMovieProvider)(r);
            final id = owned?.id ?? Movie.idFor(r.id, series: r.isSeries);
            context.push('/pelicula/${Uri.encodeComponent(id)}', extra: r);
          },
        );
      },
    );
  }
}

/// A service's own logo before its row's name.
class _Logo extends StatelessWidget {
  const _Logo(this.streamer);
  final Streamer streamer;

  @override
  Widget build(BuildContext context) {
    final url = MovieResult.image(streamer.logo, 'w92');
    if (url == null) {
      return const ExploreIcon(Icons.live_tv_rounded, color: SunnyColors.sol);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: NetImage(url: url, width: 20, height: 20, decodeWidth: 64),
    );
  }
}
