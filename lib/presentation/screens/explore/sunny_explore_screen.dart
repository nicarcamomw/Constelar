import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/logic/festivity.dart';
import '../../../domain/logic/set_aside.dart';
import '../../../domain/logic/tonight.dart' show DayPart, dayPartOf;
import '../../../domain/sunny/movie.dart';
import '../../../domain/sunny/movie_filters.dart';
import '../../../domain/sunny/movie_result.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/app_shell.dart' show navBarClearance, searchTab;
import '../../navigation/router.dart' show branchKeys;
import '../../state/aside_providers.dart';
import '../../state/my_streamers_providers.dart';
import '../../state/explore_providers.dart';
import '../../state/library_providers.dart'
    show hourTurnProvider, clockProvider, todayProvider;
import '../../state/live_watch.dart';
import '../../state/season_providers.dart';
import '../../state/movie_providers.dart'
    show
        SearchKind,
        movieActionsProvider,
        movieExploreGenreProvider,
        movieFiltersProvider,
        movieSearchKindProvider,
        movieSearchTextProvider,
        ownedMovieProvider;
import '../../widgets/arrive.dart' show AheadOfScroll;
import '../../widgets/explore/aside_list.dart';
import '../../widgets/explore/explore_parts.dart';
import '../../widgets/explore/hero_sky.dart';
import '../../widgets/library/tonight_card.dart' show dayPartName;
import '../../widgets/explore/explore_shapes.dart';
import '../../widgets/explore/surprise.dart';
import '../../widgets/hero_flight.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/net_image.dart';
import '../../widgets/search/refine.dart' show KindItem, KindSwitch;
import '../../widgets/search/search_header.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../../widgets/sliver_swap.dart';
import '../sunny/movies/movie_grid.dart' show MovieTile, holdMovieResult;
import '../sunny/movies/movie_quick_menu.dart' show showMovieQuickMenu;
import '../sunny/movies/movie_visuals.dart';

/// Sunny's Explorar: a star that brings something by luck, what's on this
/// week in large cards, then rows to wander
/// through (what goes with the time of the year, the week's ranking, its movies and
/// series, the animated ones, what's coming, what streams on the Controller's services, the
/// decade's best, the classics), all of it or only films, series or the
/// animated ones. What's already in the library is left out,
/// and each title is in one place only.
class SunnyExploreScreen extends ConsumerStatefulWidget {
  const SunnyExploreScreen({super.key});

  /// How many featured cards, and how many in the week's ranking.
  static const _featured = 6, _ranked = 10;

  static const _tileWidth = 112.0;

  @override
  ConsumerState<SunnyExploreScreen> createState() => _SunnyExploreState();
}

class _SunnyExploreState extends ConsumerState<SunnyExploreScreen>
    with ExploreAwake {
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

  static Object _key(MovieResult r) => (r.id, r.isSeries);

  static AsideTitle _asideOf(MovieResult r) =>
      AsideTitle(id: r.id, series: r.isSeries, title: r.title, art: r.poster);

  void _aside(MovieResult r) =>
      putAside(context, ref, Ambiente.sunny, _asideOf(r));

  /// The rows the large cards take from, by what's shown: the week's films
  /// and series, or the animated ones of each.
  static Map<String, SunnyShelf> _heads(SunnyLens lens) => {
    if (lens == SunnyLens.cartoons) ...{
      'cartoons': _cartoons,
      'cartoonSeries': _cartoonSeries,
    } else ...{
      if (lens != SunnyLens.series)
        'movies': SunnyShelf(
          trending: true,
          series: false,
          // Its first page is the ranking's.
          past: lens == SunnyLens.all ? 0 : 1,
        ),
      if (lens != SunnyLens.movies)
        'series': SunnyShelf(
          trending: true,
          series: true,
          past: lens == SunnyLens.all ? 0 : 1,
        ),
    },
  };

  static const _cartoons = SunnyShelf(
    series: false,
    filters: MovieFilters(cartoons: true),
    genre: 'animacion',
  );
  static const _cartoonSeries = SunnyShelf(series: true, genre: 'animacion');

  Future<void> _renew() => renew(
    () => [
      for (final shelf in _heads(ref.read(sunnyLensProvider)).values)
        ref.read(sunnyShelfProvider(shelf).future),
    ],
  );

  /// Short ones worth it, on the services they have: over before bed.
  static SunnyShelf _tonight(SunnyLens lens, List<Streamer> mine) => SunnyShelf(
    series: lens == SunnyLens.series,
    filters: MovieFilters(
      short: true,
      minRating: 6,
      // As many as the backend takes.
      streamers: mine.take(12).toSet(),
    ),
    genre: lens.genre,
  );

  /// Each row [lens] shows, from the top: its id, what leads its name, its
  /// name, and what it asks. With no name or nothing to ask, one of the
  /// services', still to be known ([streamers]).
  List<(String, Widget, String?, SunnyShelf?)> _rows(
    SunnyLens lens, {
    required Festivity? festivity,
    required LikedTitle? liked,
    required String? genre,
    required List<Streamer>? streamers,
    required DayPart part,
    required List<Streamer> mine,
  }) {
    final l = context.l;
    final heads = _heads(lens);
    final cartoons = lens == SunnyLens.cartoons;
    Widget icon(IconData i) => ExploreIcon(i, color: SunnyColors.sol);
    SunnyShelf of(MovieFilters filters) =>
        SunnyShelf(series: lens.kind, filters: filters, genre: lens.genre);
    return [
      // First, while it lasts: what goes with the time of the year.
      if (festivity != null)
        (
          'festivity:${festivity.name}',
          FestivityGlyph(festivity, color: SunnyColors.sol),
          l.exploreWatchOn(festivityName(l, festivity)),
          of(MovieFilters(festivity: festivity)),
        ),
      if (!cartoons)
        (
          'top',
          icon(Icons.leaderboard_rounded),
          l.exploreTopWeek(SunnyExploreScreen._ranked),
          SunnyShelf(trending: true, series: lens.kind),
        ),
      if (dayPartName(l, part) case (final name, final mark))
        ('tonight', icon(mark), name, _tonight(lens, mine)),
      if (heads['movies'] case final shelf?)
        ('movies', icon(Icons.local_movies_rounded), l.exploreMoviesNow, shelf),
      if (heads['series'] case final shelf?)
        ('series', icon(Icons.live_tv_rounded), l.exploreSeriesNow, shelf),
      if (cartoons) ...[
        ('cartoons', icon(Icons.castle_rounded), l.exploreCartoons, _cartoons),
        (
          'cartoonSeries',
          icon(Icons.live_tv_rounded),
          l.exploreCartoonSeries,
          _cartoonSeries,
        ),
      ],
      if (liked != null)
        (
          'liked:${liked.tmdbId}',
          const SizedBox.shrink(),
          l.exploreBecause(liked.title),
          SunnyShelf(series: liked.series, like: liked.tmdbId),
        ),
      if (lens == SunnyLens.all || lens == SunnyLens.movies)
        ('cartoons', icon(Icons.castle_rounded), l.exploreCartoons, _cartoons),
      (
        'upcoming',
        icon(Icons.event_rounded),
        l.exploreUpcomingMovies,
        SunnyShelf(
          series: lens.kind ?? false,
          filters: const MovieFilters(
            era: GameEra.upcoming,
            sort: GameSort.popular,
          ),
          genre: lens.genre,
        ),
      ),
      // Three rooms from the start: what's under them doesn't move as the
      // services come to be known.
      for (var i = 0; i < 3; i++)
        switch (streamers?.elementAtOrNull(i)) {
          final s? => (
            'streamer:$i',
            _Logo(s),
            l.exploreOn(s.name),
            of(MovieFilters(streamers: {s})),
          ),
          null => (
            'streamer:$i',
            const LoadingBlock(width: 20, height: 20, radius: 5),
            null,
            null,
          ),
        },
      if (genre != null && !cartoons)
        (
          'genre:$genre',
          icon(Icons.local_activity_rounded),
          l.exploreBestOf(movieGenreName(l, genre)),
          SunnyShelf(
            series: lens.kind,
            filters: const MovieFilters(sort: GameSort.rating),
            genre: genre,
          ),
        ),
      if (lens != SunnyLens.series)
        (
          'cartoonsBest',
          icon(Icons.auto_fix_high_rounded),
          l.exploreCartoonsBest,
          const SunnyShelf(
            series: false,
            filters: MovieFilters(cartoons: true, sort: GameSort.rating),
            genre: 'animacion',
          ),
        ),
      if (cartoons)
        (
          'cartoonSeriesBest',
          icon(Icons.auto_awesome_rounded),
          l.exploreCartoonSeriesBest,
          const SunnyShelf(
            series: true,
            filters: MovieFilters(sort: GameSort.rating),
            genre: 'animacion',
          ),
        ),
      (
        'decade',
        icon(Icons.auto_awesome_rounded),
        l.exploreDecadeBest,
        of(const MovieFilters(era: GameEra.y2020s, sort: GameSort.rating)),
      ),
      (
        'classics',
        icon(Icons.theaters_rounded),
        l.exploreClassics,
        of(const MovieFilters(era: GameEra.classic, sort: GameSort.rating)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    ref.watchLive(todayProvider);
    final now = ref.read(clockProvider)();
    final lens = ref.watchLive(sunnyLensProvider);
    ref.watchLive(hourTurnProvider);
    final mine = ref.watchLive(myStreamersProvider);
    final streamers = awake
        ? ref.watchLive(exploreStreamersProvider)
        : const AsyncLoading<List<Streamer>>();
    // Only what isn't in the library yet, nor put aside.
    final known = ref.watchLive(exploreKnownProvider).title;
    final aside = ref.watchLive(asideProvider(Ambiente.sunny));
    bool gone(MovieResult r) => aside.has(r.id, series: r.isSeries);
    List<MovieResult> fresh(Iterable<MovieResult>? came) => [
      for (final r in came ?? const <MovieResult>[])
        if (!known(r) && !leftOut(aside, r.id, series: r.isSeries)) r,
    ];
    // What's put aside goes once each has its place: the others keep theirs.
    List<MovieResult> kept(List<MovieResult> dealt) => [
      for (final r in dealt)
        if (!gone(r)) r,
    ];
    final once = this.once((known, lens), aside);
    // Its own: what's like one of the most liked, and the genre most seen.
    final liked = ref.watchLive(sunnyLikedProvider(lens));
    final rows = _rows(
      lens,
      festivity: ref.watchLive(festivityProvider),
      liked: liked,
      genre: ref.watchLive(sunnyTopGenreProvider),
      streamers: streamers.value,
      part: dayPartOf(now),
      mine: mine,
    );
    AsyncValue<List<MovieResult>> ranking() => awake
        ? ref.watchLive(sunnyRankingProvider(lens.kind))
        : const AsyncLoading();
    final asked = [
      for (final (id, _, _, shelf) in rows)
        if (id == 'top')
          ranking()
        else if (shelf == null)
          streamers.isLoading
              ? const AsyncLoading<List<MovieResult>>()
              : const AsyncData(<MovieResult>[])
        else
          _ask(shelf),
    ];
    // Nothing came at all (offline, the backend asleep): one notice, not
    // a screen of empty rows.
    final failed =
        asked.every((a) => !a.isLoading && (a.value?.isEmpty ?? true)) &&
        asked.any((a) => a.hasError);

    // The large cards: the head rows' in turns, past the ones of the ranking
    // (which come whole, right under them).
    final heads = _heads(lens);
    final hasRanking = rows.any((r) => r.$1 == 'top');
    final weekly = [
      hasRanking ? ranking() : const AsyncData(<MovieResult>[]),
      for (final shelf in heads.values) _ask(shelf),
    ];
    final (week, round) = together(lens, weekly);
    final waiting =
        weekly.any((a) => a.isLoading) && week.any((came) => came == null);
    final headOf = {for (final (i, id) in heads.keys.indexed) id: week[i + 1]};
    once.only({#featured, for (final r in rows) r.$1});
    final places = once.share(
      'top',
      (week[0] ?? const []).take(SunnyExploreScreen._ranked).toList(),
      _key,
      whole: true,
    );
    final placeOf = {for (final (i, r) in places.indexed) _key(r): i + 1};
    // Its place is its place: one put aside leaves the others theirs.
    final ranked = kept(places);
    List<MovieResult> wide(Iterable<MovieResult>? came) => [
      for (final r in fresh(came))
        if (r.backdrop != null) r,
    ];
    final (first, second) = switch (headOf.values.toList()) {
      [final a, final b, ...] => (wide(a), wide(b)),
      // Only a kind: the rest of its ranking; pulled down, its row's.
      final one => (
        [
          if (round > 0) ...wide(one.first),
          ...wide(week[0]?.skip(SunnyExploreScreen._ranked)),
          if (round == 0) ...wide(one.first),
        ],
        const <MovieResult>[],
      ),
    };
    final featured = waiting
        ? const <MovieResult>[]
        : kept(
            once.share(
              #featured,
              [
                for (var i = 0; i < first.length || i < second.length; i++) ...[
                  ?first.elementAtOrNull(i),
                  ?second.elementAtOrNull(i),
                ],
              ],
              _key,
              most: SunnyExploreScreen._featured,
              least: 1,
            ),
          );
    final weekContent = [for (final w in week) contentOf(w, _key)];

    // Another lens' rows are others, though some ask the same.
    String own(String id) => lens == SunnyLens.all ? id : '${lens.name}/$id';
    final shelves = <Widget>[];
    for (final (i, (id, lead, title, shelf)) in rows.indexed) {
      final a = asked[i];
      final fromLiked = shelf?.like != null;
      // The week's rows come after the large cards have taken theirs.
      final (came, coming) = switch (id) {
        'top' => (week[0], a.isLoading && week[0] == null),
        _ when headOf.containsKey(id) => (headOf[id], waiting),
        _ => (a.value, a.isLoading && !a.hasValue),
      };
      final upcoming = id == 'upcoming';
      final soon = {
        if (upcoming)
          for (final r in came ?? const <MovieResult>[])
            _key(r): Coming(r.releaseDate, year: r.year, now: now),
      };
      List<MovieResult> bySoonest(List<MovieResult> all) =>
          all..sort((a, b) => soon[_key(a)]!.compareTo(soon[_key(b)]!));
      final items = coming
          ? const <MovieResult>[]
          : id == 'top'
          ? ranked
          : kept(
              once.share(id, [
                for (final r in upcoming ? bySoonest(fresh(came)) : fresh(came))
                  if (!(soon[_key(r)]?.gone ?? false) &&
                      // What's like an animated one isn't always one.
                      (!fromLiked ||
                          lens.shows(isSeries: r.isSeries, genres: r.genres)))
                    r,
              ], _key),
            );
      // A row that failed or came empty is left out.
      final none = !coming && items.isEmpty;
      shelves.add(
        keep(
          own(id),
          [
            coming,
            items,
            title,
            if (upcoming) ref.read(todayProvider),
            if (id == 'tonight') mine.isEmpty,
          ],
          () => ExploreRow(
            key: ValueKey(own(id)),
            shelf: none
                ? null
                : ExploreShelf(
                    storageKey: 'sunny:explorar:${own(id)}',
                    content: contentOf(came, _key),
                    idOf: coming ? null : (k) => _key(items[k]),
                    // A "Porque te gustó" row is whole as it is.
                    onMore: coming || shelf == null || fromLiked
                        ? null
                        : () => _more(shelf),
                    moreLabel: l.movieShelfSeeAll,
                    accent: SunnyColors.sol,
                    title: title,
                    detail: id != 'tonight'
                        ? null
                        : _tonightDetail(l, lens, mine),
                    lead: lead,
                    header: fromLiked ? _LikedHeader(liked!) : null,
                    count: coming ? null : items.length,
                    tileWidth: upcoming ? ComingCard.width : _tileWidth,
                    pictureHeight: _tileWidth * 3 / 2,
                    height: upcoming ? _comingHeight : null,
                    waitingTile: upcoming
                        ? (_) => ComingCard.waiting(_comingCover)
                        : null,
                    widthOf: id == 'top'
                        ? (k) => RankedTile.width(
                            coming ? k + 1 : placeOf[_key(items[k])]!,
                            _tileWidth,
                          )
                        : null,
                    itemBuilder: (context, k) {
                      final r = items[k];
                      final tile = MovieTile(
                        result: r,
                        onAside: () => _aside(r),
                      );
                      return switch (id) {
                        'top' => RankedTile(
                          rank: placeOf[_key(r)]!,
                          pictureHeight: _tileWidth * 3 / 2,
                          child: tile,
                        ),
                        'upcoming' => _Coming(
                          r,
                          soon[_key(r)]!,
                          now,
                          onAside: () => _aside(r),
                        ),
                        _ => tile,
                      };
                    },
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
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.md,
        ),
        sliver: SliverToBoxAdapter(
          child: KindSwitch(
            accent: SunnyColors.sol,
            value: lens,
            onChanged: ref.read(sunnyLensProvider.notifier).set,
            items: [
              KindItem(
                SunnyLens.all,
                l.movieKindAll,
                Icons.auto_awesome_mosaic_rounded,
              ),
              KindItem(
                SunnyLens.movies,
                l.movieKindMovies,
                Icons.movie_rounded,
              ),
              KindItem(
                SunnyLens.series,
                l.movieKindSeries,
                Icons.live_tv_rounded,
              ),
              KindItem(
                SunnyLens.cartoons,
                l.exploreCartoonsKind,
                Icons.castle_rounded,
              ),
            ],
          ),
        ),
      ),
      SliverSwap(
        id: lens,
        sliver: SliverMainAxisGroup(
          slivers: [
            if (failed)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                sliver: SliverToBoxAdapter(
                  child: SearchTroubleNotice(
                    error: asked.firstWhere((a) => a.hasError).error!,
                    onRetry: () {
                      ref.invalidate(sunnyRankingProvider);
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
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  0,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                sliver: SliverToBoxAdapter(
                  child: SurpriseDoor(
                    detail: switch (lens) {
                      SunnyLens.all => l.surpriseTitles,
                      SunnyLens.movies => l.surpriseMovie,
                      SunnyLens.series => l.surpriseSeries,
                      SunnyLens.cartoons => l.surpriseCartoon,
                    },
                    onTap: () => _surprise(context, ref, lens),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: keep(
                  own('featured'),
                  [waiting, featured, weekContent],
                  () => _Featured(
                    featured,
                    waiting: waiting,
                    content: Object.hashAll(weekContent),
                    onAside: _aside,
                  ),
                ),
              ),
              // Laid out as they scroll near, not all on the first frame.
              SliverList.list(children: shelves),
            ],
          ],
        ),
      ),
      SliverToBoxAdapter(
        child: AsideLink(
          world: Ambiente.sunny,
          cover: (t, width) => MoviePoster(
            url: MovieResult.image(t.art, 'w92'),
            title: t.title,
            width: width,
            named: false,
          ),
        ),
      ),
      SliverToBoxAdapter(child: SizedBox(height: navBarClearance(context))),
    ];
    return HeroSky(
      child: ExplorePull(
        onRenew: _renew,
        child: AheadOfScroll(
          reach: 2000,
          builder: (context, ahead) => CustomScrollView(
            key: const PageStorageKey('sunny:explorar'),
            physics: const AlwaysScrollableScrollPhysics(),
            scrollCacheExtent: ahead,
            slivers: slivers,
          ),
        ),
      ),
    );
  }

  static String _tonightDetail(
    AppLocalizations l,
    SunnyLens lens,
    List<Streamer> mine,
  ) {
    final what = lens == SunnyLens.series
        ? l.exploreTonightSeries(MovieFilters.shortEpisode)
        : l.exploreTonightMovies(formatRuntime(l, MovieFilters.shortFilm));
    return mine.isEmpty ? what : '$what · ${l.exploreOnMine}';
  }

  static const _comingCover = ComingCard.coverWidth * 3 / 2;
  static final _comingHeight = ComingCard.height(_comingCover);
}

/// Where [r] opens: its ficha, drawn at once from what's known here.
void _open(BuildContext context, WidgetRef ref, MovieResult r) {
  final owned = ref.read(ownedMovieProvider)(r);
  final id = owned?.id ?? Movie.idFor(r.id, series: r.isSeries);
  LandingGlow.takeOff(context);
  context.push('/pelicula/${Uri.encodeComponent(id)}', extra: r);
}

/// What a poster's long press says to a screen reader, as a list.
void _menu(BuildContext context, MovieResult r, VoidCallback onAside) {
  final box = context.findRenderObject() as RenderBox?;
  showMovieQuickMenu(
    context,
    r,
    at: box == null
        ? Offset.zero
        : box.localToGlobal(box.size.center(Offset.zero)),
    onAside: onAside,
  );
}

/// [r]'s poster, that flies to its ficha and back.
class _FlyingPoster extends StatelessWidget {
  const _FlyingPoster(this.r, this.id, {required this.width});
  final MovieResult r;
  final String id;
  final double width;

  @override
  Widget build(BuildContext context) => LandingGlow(
    tag: 'poster:$id',
    color: SunnyColors.sol,
    round: 0.08,
    child: Hero(
      tag: 'poster:$id',
      flightShuttleBuilder: flyFromBelow,
      child: MoviePoster(
        url: MovieResult.image(r.poster, 'w185'),
        title: r.title,
        width: width,
      ),
    ),
  );
}

/// The large cards.
class _Featured extends StatelessWidget {
  const _Featured(
    this.items, {
    required this.waiting,
    required this.content,
    required this.onAside,
  });
  final void Function(MovieResult) onAside;
  final List<MovieResult> items;

  /// Still coming: their shape meanwhile.
  final bool waiting;
  final Object content;

  @override
  Widget build(BuildContext context) {
    if (!waiting && items.isEmpty) return const SizedBox.shrink();
    return ExploreHero(
      count: waiting ? null : items.length,
      content: content,
      accent: SunnyColors.sol,
      idOf: (i) => (items[i].id, items[i].isSeries),
      itemBuilder: (context, i) =>
          _Card(items[i], onAside: () => onAside(items[i])),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card(this.r, {required this.onAside});
  final VoidCallback onAside;
  final MovieResult r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watchLive(ownedMovieProvider.select((of) => of(r)));
    final rating = r.rating;
    final kind = r.isSeries ? l.movieSeriesBadge : l.movieMovieBadge;
    final width = MediaQuery.sizeOf(context).width * 0.88;
    void open() => _open(context, ref, r);
    return ExploreHeroCard(
      art: MovieResult.image(
        r.backdrop,
        MovieResult.backdropSize(
          width * MediaQuery.devicePixelRatioOf(context),
        ),
      ),
      cover: _FlyingPoster(
        r,
        owned?.id ?? Movie.idFor(r.id, series: r.isSeries),
        width: 58,
      ),
      title: r.title,
      mark: owned == null ? null : MovieStatusDot(status: owned.status),
      semantics: [
        r.title,
        kind,
        if (r.year != null) '${r.year}',
        if (rating != null && rating > 0) 'TMDB ${formatPercent(rating)}',
        if (owned != null) owned.status.label(l, series: r.isSeries),
      ].join(', '),
      hint: l.movieHoldToAdd,
      meta: _metaOf(l, r),
      colors: const [SunnyColors.arrebol, SunnyColors.ocaso],
      onTap: open,
      onLongPress: () => _menu(context, r, onAside),
      onHold: (from, finger) => holdMovieResult(
        context,
        ref,
        r,
        from: from,
        finger: finger,
        open: open,
        onAside: onAside,
      ),
    );
  }
}

/// The kind, the year and the rating, under a large card's name.
List<Widget> _metaOf(AppLocalizations l, MovieResult r) => [
  ExploreMeta(
    r.isSeries ? l.movieSeriesBadge : l.movieMovieBadge,
    icon: r.isSeries ? Icons.live_tv_rounded : Icons.movie_rounded,
  ),
  if (releaseLine(r.year, r.releaseDate) case final line?) ExploreMeta(line),
  if (r.rating case final rating? when rating > 0)
    ExploreMeta(
      formatPercent(rating),
      icon: Icons.star_rounded,
      color: SunnyColors.sol,
    ),
];

/// A film still to come, with its day.
class _Coming extends ConsumerWidget {
  const _Coming(this.r, this.when, this.now, {required this.onAside});
  final VoidCallback onAside;
  final MovieResult r;
  final Coming when;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watchLive(ownedMovieProvider.select((of) => of(r)));
    void open() => _open(context, ref, r);
    return ComingCard(
      cover: _FlyingPoster(
        r,
        owned?.id ?? Movie.idFor(r.id, series: r.isSeries),
        width: ComingCard.coverWidth,
      ),
      title: r.title,
      day: when.line(l, now),
      countdown: when.countdown(l),
      mark: owned == null ? null : MovieStatusDot(status: owned.status),
      hint: l.movieHoldToAdd,
      onTap: open,
      onLongPress: () => _menu(context, r, onAside),
      onHold: (from, finger) => holdMovieResult(
        context,
        ref,
        r,
        from: from,
        finger: finger,
        open: open,
        onAside: onAside,
      ),
    );
  }
}

/// What "Porque te gustó" starts from.
class _LikedHeader extends StatelessWidget {
  const _LikedHeader(this.liked);
  final LikedTitle liked;

  @override
  Widget build(BuildContext context) => LikedBanner(
    title: liked.title,
    cover: MoviePoster(
      url: MovieResult.image(liked.poster, 'w185'),
      title: liked.title,
      width: 44,
      named: false,
    ),
    art: MovieResult.image(liked.backdrop, 'w780'),
    onTap: () => context.push('/pelicula/${Uri.encodeComponent(liked.id)}'),
  );
}

/// "Sorpréndeme": a film or series of a genre liked, not yet in the library,
/// of what [lens] shows.
void _surprise(BuildContext context, WidgetRef ref, SunnyLens lens) {
  final l = context.l;
  final surprises = ref.read(sunnySurprisesProvider(lens));
  showSurprise(
    context,
    again: l.surpriseAgain,
    keep: l.movieStatusPorVer,
    keepIcon: MovieStatus.porVer.icon,
    next: () async {
      final found = await surprises.next();
      if (found == null) return null;
      final (title: r, :genre) = found;
      return SurpriseFind(
        title: r.title,
        reason: genre == null
            ? l.surpriseLuck
            : l.tonightGenre(movieGenreName(l, genre)),
        meta: _metaOf(l, r),
        summary: r.summary,
        art: MovieResult.image(r.backdrop, 'w780'),
        coverUrl: MovieResult.image(r.poster, 'w342'),
        cover: (width) => MoviePoster(
          url: MovieResult.image(r.poster, 'w342'),
          title: r.title,
          width: width,
          glow: 0.6,
        ),
        kept: (ref) =>
            ref.watch(ownedMovieProvider.select((of) => of(r))) != null,
        open: (context) => _open(context, ref, r),
        aside: (context) => putAside(
          context,
          ref,
          Ambiente.sunny,
          _SunnyExploreState._asideOf(r),
        ),
        keep: (context) async {
          final actions = ref.read(movieActionsProvider);
          final m = await actions.add(r, MovieStatus.porVer);
          if (!context.mounted) return;
          showSunnySnack(
            context,
            l.movieKeptAs(m.title, l.movieStatusPorVer),
            icon: MovieStatus.porVer.icon,
            action: l.movieUndo,
            onAction: () => actions.delete(m),
          );
        },
      );
    },
  );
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
