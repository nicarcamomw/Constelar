import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game_filters.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/app_shell.dart' show navBarClearance, searchTab;
import '../../navigation/router.dart' show branchKeys;
import '../../state/explore_providers.dart';
import '../../state/live_watch.dart';
import '../../state/season_providers.dart';
import '../../state/search_providers.dart'
    show gameFiltersProvider, searchTextProvider, trendingProvider;
import '../../widgets/arrive.dart' show AheadOfScroll;
import '../../widgets/explore/explore_parts.dart';
import '../../widgets/game/game_visuals.dart' show kCoverAspect;
import '../../widgets/search/search_header.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../search/result_sheet.dart';
import '../search/search_screen.dart' show ResultCover, ResultTile;

/// Tsuki's Explorar: the worlds shining this year up top, then rows to
/// wander through (what goes with the time of the year, what's coming, the
/// decade's best, each family of consoles, the classics). What's already in
/// the library is left out.
class TsukiExploreScreen extends ConsumerStatefulWidget {
  const TsukiExploreScreen({super.key});

  static final _rows = <(String, IconData, GameFilters?)>[
    ('shining', Icons.auto_awesome_rounded, null),
    (
      'upcoming',
      Icons.event_rounded,
      const GameFilters(era: GameEra.upcoming, sort: GameSort.popular),
    ),
    (
      'decade',
      Icons.workspace_premium_rounded,
      const GameFilters(era: GameEra.y2020s, sort: GameSort.rating),
    ),
    for (final f in [
      PlatformFamily.nintendo,
      PlatformFamily.playstation,
      PlatformFamily.xbox,
      PlatformFamily.pc,
    ])
      (
        'family:${f.name}',
        Icons.sports_esports_rounded,
        GameFilters(families: {f}, era: GameEra.y2020s, sort: GameSort.popular),
      ),
    (
      'classics',
      Icons.history_edu_rounded,
      const GameFilters(era: GameEra.classic, sort: GameSort.rating),
    ),
  ];

  /// How many featured cards; the rest of this year's go in their row.
  static const _featured = 5;

  static const _tileWidth = 112.0;

  @override
  ConsumerState<TsukiExploreScreen> createState() => _TsukiExploreState();

  static String _title(AppLocalizations l, String id) => switch (id) {
    'shining' => l.exploreWorldsNow,
    'upcoming' => l.exploreUpcomingWorlds,
    'decade' => l.exploreDecadeBest,
    'classics' => l.exploreClassics,
    _ => l.exploreOn(
      PlatformFamily.values.byName(id.substring('family:'.length)).label,
    ),
  };
}

class _TsukiExploreState extends ConsumerState<TsukiExploreScreen>
    with ExploreAwake {
  static final _rows = TsukiExploreScreen._rows;
  static const _featured = TsukiExploreScreen._featured;
  static const _tileWidth = TsukiExploreScreen._tileWidth;

  /// The whole of a row, in Buscar: its filters on, nothing typed.
  void _more(GameFilters? filters) {
    ref.read(searchTextProvider.notifier).setNow('');
    ref.read(gameFiltersProvider.notifier).set(filters ?? const GameFilters());
    context.go('/buscar');
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => jumpTabToTop(branchKeys[searchTab].currentContext),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    // Their shapes until Explorar is first seen.
    AsyncValue<List<GameResult>> ask(GameFilters? f) => awake
        ? ref.watchLive(tsukiShelfProvider(f))
        : const AsyncLoading<List<GameResult>>();
    // Only what isn't in the library yet.
    final known = ref.watchLive(exploreKnownProvider).world;
    List<GameResult> fresh(List<GameResult>? came) => [
      for (final r in came ?? const <GameResult>[])
        if (!known(r)) r,
    ];
    // Its own: what's like one of the stars most liked, and the
    // constellation most crossed.
    final liked = ref.watchLive(tsukiLikedProvider);
    final genre = ref.watchLive(tsukiTopGenreProvider);
    final best = genre == null
        ? null
        : GameFilters(genre: genre, sort: GameSort.rating);
    // First, while it lasts: what goes with the time of the year.
    final festivity = ref.watchLive(festivityProvider);
    final festive = festivity == null
        ? null
        : GameFilters(festivity: festivity);
    // (id, what leads its name, title, filters for "Ver todo" or none, what came).
    final rows =
        <
          (
            String,
            Widget,
            String,
            GameFilters?,
            bool,
            AsyncValue<List<GameResult>>,
          )
        >[
          if (festive != null)
            (
              'festivity:${festivity!.name}',
              FestivityGlyph(festivity, color: AppColors.seron),
              l.explorePlayOn(festivityName(l, festivity)),
              festive,
              true,
              ask(festive),
            ),
          for (final (id, icon, filters) in _rows) ...[
            (
              id,
              ExploreIcon(icon, color: AppColors.seron),
              TsukiExploreScreen._title(l, id),
              filters,
              true,
              ask(filters),
            ),
            if (id == 'shining' && liked != null)
              (
                'liked:${liked.igdbId}',
                const ExploreIcon(
                  Icons.favorite_rounded,
                  color: AppColors.seron,
                ),
                l.exploreBecause(liked.title),
                null,
                false,
                awake
                    ? ref.watchLive(tsukiSimilarShelfProvider(liked.igdbId))
                    : const AsyncLoading<List<GameResult>>(),
              ),
            if (id == 'decade' && best != null)
              (
                'genre:$genre',
                const ExploreIcon(
                  Icons.auto_awesome_motion_rounded,
                  color: AppColors.seron,
                ),
                l.exploreBestOf(l.genre(genre!)),
                best,
                true,
                ask(best),
              ),
          ],
        ];
    final trending = rows.firstWhere((r) => r.$1 == 'shining').$6;
    final waiting = trending.isLoading && !trending.hasValue;
    final shining = fresh(trending.value);
    // Nothing came at all (offline, the backend asleep): one notice, not
    // a screen of empty rows.
    final failed = rows.every((r) => r.$6.hasError && !r.$6.isLoading);
    final shelves = <Widget>[];
    for (final (id, lead, title, filters, more, a) in rows) {
      final waiting = a.isLoading && !a.hasValue;
      final came = fresh(a.value);
      var items = came;
      // This year's: the ones not featured above, if enough are left.
      if (id == 'shining' && items.length >= _featured + 4) {
        items = items.skip(_featured).toList();
      }
      // A row that failed or came empty is left out.
      final none = !waiting && items.isEmpty;
      shelves.add(
        keep(
          id,
          [waiting, came, title],
          () => ExploreRow(
            key: ValueKey(id),
            shelf: none
                ? null
                : ExploreShelf(
                    storageKey: 'tsuki:explorar:$id',
                    title: title,
                    onMore: waiting || !more ? null : () => _more(filters),
                    moreLabel: l.movieShelfSeeAll,
                    accent: AppColors.seron,
                    lead: lead,
                    count: waiting ? null : items.length,
                    tileWidth: _tileWidth,
                    pictureHeight: _tileWidth / kCoverAspect,
                    itemBuilder: (context, k) => ResultTile(result: items[k]),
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
        sliver: SliverToBoxAdapter(
          child: SearchHeader(
            title: l.navExplore,
            look: SearchHeaderLook.tsuki,
          ),
        ),
      ),
      if (failed)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverToBoxAdapter(
            child: SearchTroubleNotice(
              error: trending.error!,
              onRetry: () {
                ref.invalidate(trendingProvider);
                ref.invalidate(tsukiShelfProvider);
                ref.invalidate(tsukiSimilarShelfProvider);
              },
              accent: AppColors.seron,
              unreachable: l.searchUnreachable,
              notConnectedBody: l.searchNotConnectedBody,
            ),
          ),
        )
      else ...[
        SliverToBoxAdapter(
          child: keep(#featured, [
            waiting,
            shining,
          ], () => _Featured(shining, waiting: waiting)),
        ),
        // Laid out as they scroll near, not all on the first frame.
        SliverList.list(children: shelves),
      ],
      SliverToBoxAdapter(child: SizedBox(height: navBarClearance(context))),
    ];
    return AheadOfScroll(
      reach: 2000,
      builder: (context, ahead) => CustomScrollView(
        key: const PageStorageKey('tsuki:explorar'),
        scrollCacheExtent: ahead,
        slivers: slivers,
      ),
    );
  }
}

/// This year's shining worlds, as featured cards: a scene of each when it
/// comes (asked once per world), its cover's dusk meanwhile.
class _Featured extends ConsumerWidget {
  const _Featured(this.shining, {required this.waiting});
  final List<GameResult> shining;

  /// Still coming: their shape meanwhile.
  final bool waiting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final items = shining.take(TsukiExploreScreen._featured).toList();
    if (!waiting && items.isEmpty) return const SizedBox.shrink();
    return ExploreHero(
      count: waiting ? null : items.length,
      accent: AppColors.seron,
      itemBuilder: (context, i) => _Card(items[i], l),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card(this.result, this.l);
  final GameResult result;
  final AppLocalizations l;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = result;
    final rating = r.rating;
    final art = r.screenshots.isNotEmpty
        ? GameResult.screenshotUrl(r.screenshots.first, size: 't_720p')
        : ref.watch(tsukiSceneProvider(r.id)).value;
    final families = PlatformFamily.ofAll(r.platforms);
    return ExploreHeroCard(
      art: art,
      cover: ResultCover(result: r, width: 58),
      title: r.name,
      semantics: [
        r.name,
        if (r.year != null) '${r.year}',
        if (rating != null && rating > 0) formatPercent(rating),
      ].join(', '),
      meta: [
        if (releaseLine(r.year, r.releaseDate, precision: r.precision)
            case final line?)
          ExploreMeta(line, icon: Icons.event_rounded),
        if (rating != null && rating > 0)
          ExploreMeta(
            formatPercent(rating),
            icon: Icons.star_rounded,
            color: AppColors.seron,
          ),
        if (families.isNotEmpty)
          Text(
            families.map((f) => f.label).join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w600,
              color: AppColors.lunaFaint,
            ),
          ),
      ],
      colors: const [AppColors.nebulosa, AppColors.vacio],
      onTap: () => showResultSheet(context, r),
    );
  }
}
