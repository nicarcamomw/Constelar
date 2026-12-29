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
import '../../state/library_providers.dart' show clockProvider, todayProvider;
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
import '../../widgets/explore/explore_parts.dart';
import '../../widgets/explore/explore_shapes.dart';
import '../../widgets/explore/surprise.dart';
import '../../widgets/hero_flight.dart';
import '../../widgets/loading_block.dart';
import '../../widgets/net_image.dart';
import '../../widgets/search/search_header.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../sunny/movies/movie_grid.dart' show MovieTile, holdMovieResult;
import '../sunny/movies/movie_quick_menu.dart' show showMovieQuickMenu;
import '../sunny/movies/movie_visuals.dart';

/// Sunny's Explorar: a star that brings something by luck, what's on this
/// week in large cards, then rows to wander
/// through (what goes with the time of the year, the week's ranking, its movies and
/// series, the animated ones, what's coming, what streams on the Controller's services, the
/// decade's best, the classics). What's already in the library is left out,
/// and each title is in one place only.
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

  /// How many featured cards, and how many in the week's ranking.
  static const _featured = 6, _ranked = 10;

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

  static Object _key(MovieResult r) => (r.id, r.isSeries);

  Future<void> _renew() => renew(
    () => [
      for (final (_, _, shelf) in _rows.take(2))
        ref.read(sunnyShelfProvider(shelf).future),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    ref.watchLive(todayProvider);
    final now = ref.read(clockProvider)();
    final streamers = awake
        ? ref.watchLive(exploreStreamersProvider)
        : const AsyncLoading<List<Streamer>>();
    // Only what isn't in the library yet.
    final known = ref.watchLive(exploreKnownProvider).title;
    List<MovieResult> fresh(List<MovieResult>? came) => [
      for (final r in came ?? const <MovieResult>[])
        if (!known(r)) r,
    ];
    final once = this.once(known);
    // Its own: what's like one of the most liked, and the genre most seen.
    final liked = ref.watchLive(sunnyLikedProvider);
    final genre = ref.watchLive(sunnyTopGenreProvider);
    // First, while it lasts: what goes with the time of the year.
    final festivity = ref.watchLive(festivityProvider);
    // (id, what leads its name, its name, what it asks): with no name or
    // nothing to ask, one of the services', still to be known.
    final rows = <(String, Widget, String?, SunnyShelf?)>[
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
      (
        'top',
        const ExploreIcon(Icons.leaderboard_rounded, color: SunnyColors.sol),
        l.exploreTopWeek(SunnyExploreScreen._ranked),
        _trending,
      ),
      for (final (id, icon, shelf) in _rows) ...[
        (id, ExploreIcon(icon, color: SunnyColors.sol), _title(l, id), shelf),
        if (id == 'series' && liked != null)
          (
            'liked:${liked.tmdbId}',
            const SizedBox.shrink(),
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
      // Three rooms from the start: what's under them doesn't move as the
      // services come to be known.
      for (var i = 0; i < 3; i++)
        switch (streamers.value?.elementAtOrNull(i)) {
          final s? => (
            'streamer:$i',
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
          null => (
            'streamer:$i',
            const LoadingBlock(width: 20, height: 20, radius: 5),
            null,
            null,
          ),
        },
      if (genre != null)
        (
          'genre:$genre',
          const ExploreIcon(
            Icons.local_activity_rounded,
            color: SunnyColors.sol,
          ),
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
    final asked = [
      for (final r in rows)
        r.$4 == null
            ? (streamers.isLoading
                  ? const AsyncLoading<List<MovieResult>>()
                  : const AsyncData(<MovieResult>[]))
            : _ask(r.$4!),
    ];
    // Nothing came at all (offline, the backend asleep): one notice, not
    // a screen of empty rows.
    final failed =
        asked.every((a) => !a.isLoading && (a.value?.isEmpty ?? true)) &&
        asked.any((a) => a.hasError);

    // The large cards: the week's films and series in turns, past the ones
    // of the ranking (which come whole, right under them).
    final weekly = [
      for (final shelf in [_trending, for (final r in _rows.take(2)) r.$3])
        _ask(shelf),
    ];
    final week = together(weekly);
    final waiting =
        weekly.any((a) => a.isLoading) && week.any((came) => came == null);
    once.only({#featured, for (final r in rows) r.$1});
    final ranked = once.share(
      'top',
      (week[0] ?? const []).take(SunnyExploreScreen._ranked).toList(),
      _key,
      whole: true,
    );
    final films = fresh(week[1]), series = fresh(week[2]);
    final featured = waiting
        ? const <MovieResult>[]
        : once.share(
            #featured,
            [
              for (var i = 0; i < films.length || i < series.length; i++) ...[
                if (i < films.length && films[i].backdrop != null) films[i],
                if (i < series.length && series[i].backdrop != null) series[i],
              ],
            ],
            _key,
            most: SunnyExploreScreen._featured,
            least: 1,
          );
    final weekContent = [for (final w in week) contentOf(w, _key)];

    final shelves = <Widget>[];
    for (final (i, (id, lead, title, shelf)) in rows.indexed) {
      final a = asked[i];
      // The week's rows come after the large cards have taken theirs.
      final (came, coming) = switch (id) {
        'top' => (week[0], a.isLoading && week[0] == null),
        'movies' => (week[1], waiting),
        'series' => (week[2], waiting),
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
          : once.share(id, [
              for (final r in upcoming ? bySoonest(fresh(came)) : fresh(came))
                if (!(soon[_key(r)]?.gone ?? false)) r,
            ], _key);
      // A row that failed or came empty is left out.
      final none = !coming && items.isEmpty;
      final fromLiked = shelf?.like != null;
      shelves.add(
        keep(
          id,
          [coming, items, title, if (upcoming) ref.read(todayProvider)],
          () => ExploreRow(
            key: ValueKey(id),
            shelf: none
                ? null
                : ExploreShelf(
                    storageKey: 'sunny:explorar:$id',
                    content: contentOf(came, _key),
                    // A "Porque te gustó" row is whole as it is.
                    onMore: coming || shelf == null || fromLiked
                        ? null
                        : () => _more(shelf),
                    moreLabel: l.movieShelfSeeAll,
                    accent: SunnyColors.sol,
                    title: title,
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
                        ? (k) => RankedTile.width(k + 1, _tileWidth)
                        : null,
                    itemBuilder: (context, k) => switch (id) {
                      'top' => RankedTile(
                        rank: k + 1,
                        pictureHeight: _tileWidth * 3 / 2,
                        child: MovieTile(result: items[k]),
                      ),
                      'upcoming' => _Coming(
                        items[k],
                        soon[_key(items[k])]!,
                        now,
                      ),
                      _ => MovieTile(result: items[k]),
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
      if (failed)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverToBoxAdapter(
            child: SearchTroubleNotice(
              error: asked.firstWhere((a) => a.hasError).error!,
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
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          sliver: SliverToBoxAdapter(
            child: SurpriseDoor(
              detail: l.surpriseTitles,
              onTap: () => _surprise(context, ref),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: keep(
            #featured,
            [waiting, featured, weekContent],
            () => _Featured(
              featured,
              waiting: waiting,
              content: Object.hashAll(weekContent),
            ),
          ),
        ),
        // Laid out as they scroll near, not all on the first frame.
        SliverList.list(children: shelves),
      ],
      SliverToBoxAdapter(child: SizedBox(height: navBarClearance(context))),
    ];
    return ExplorePull(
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
    );
  }

  static const _comingCover = ComingCard.coverWidth * 3 / 2;
  static final _comingHeight = ComingCard.height(_comingCover);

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

/// Where [r] opens: its ficha, drawn at once from what's known here.
void _open(BuildContext context, WidgetRef ref, MovieResult r) {
  final owned = ref.read(ownedMovieProvider)(r);
  final id = owned?.id ?? Movie.idFor(r.id, series: r.isSeries);
  LandingGlow.takeOff(context);
  context.push('/pelicula/${Uri.encodeComponent(id)}', extra: r);
}

/// What a poster's long press says to a screen reader, as a list.
void _menu(BuildContext context, MovieResult r) {
  final box = context.findRenderObject() as RenderBox?;
  showMovieQuickMenu(
    context,
    r,
    at: box == null
        ? Offset.zero
        : box.localToGlobal(box.size.center(Offset.zero)),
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
  const _Featured(this.items, {required this.waiting, required this.content});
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
      itemBuilder: (context, i) => _Card(items[i]),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card(this.r);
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
      onLongPress: () => _menu(context, r),
      onHold: (from, finger) => holdMovieResult(
        context,
        ref,
        r,
        from: from,
        finger: finger,
        open: open,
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
  const _Coming(this.r, this.when, this.now);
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
      onLongPress: () => _menu(context, r),
      onHold: (from, finger) => holdMovieResult(
        context,
        ref,
        r,
        from: from,
        finger: finger,
        open: open,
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

/// "Sorpréndeme": a film or series of a genre liked, not yet in the library.
void _surprise(BuildContext context, WidgetRef ref) {
  final l = context.l;
  final surprises = ref.read(sunnySurprisesProvider);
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
