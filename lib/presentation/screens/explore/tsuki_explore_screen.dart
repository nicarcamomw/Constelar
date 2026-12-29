import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_filters.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/app_shell.dart' show navBarClearance, searchTab;
import '../../navigation/router.dart' show branchKeys;
import '../../state/explore_providers.dart';
import '../../state/library_providers.dart'
    show clockProvider, libraryActionsProvider, todayProvider;
import '../../state/live_watch.dart';
import '../../state/season_providers.dart';
import '../../state/search_providers.dart'
    show
        libraryByIgdbProvider,
        gameFiltersProvider,
        searchTextProvider,
        trendingProvider;
import '../../widgets/arrive.dart' show AheadOfScroll;
import '../../widgets/explore/explore_parts.dart';
import '../../widgets/explore/explore_shapes.dart';
import '../../widgets/explore/surprise.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/glass/glass_controls.dart' show showGlassSnack;
import '../../widgets/search/search_header.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../search/result_sheet.dart';
import '../search/search_screen.dart'
    show ResultCover, ResultTile, holdGameResult;

/// Tsuki's Explorar: a star that brings a world by luck, some of this
/// year's in large cards, then rows to wander through (what goes with the
/// time of the year, the year's ranking, what's coming, the decade's best,
/// the Controller's own consoles, the classics). What's already in the
/// library is left out, and each world is in one place only.
class TsukiExploreScreen extends ConsumerStatefulWidget {
  const TsukiExploreScreen({super.key});

  static const _upcoming = GameFilters(
    era: GameEra.upcoming,
    sort: GameSort.popular,
  );
  static const _decade = GameFilters(
    era: GameEra.y2020s,
    sort: GameSort.rating,
  );
  static const _classics = GameFilters(
    era: GameEra.classic,
    sort: GameSort.rating,
  );

  /// How many featured cards, and how many in the year's ranking.
  static const _featured = 5, _ranked = 10;

  static const _tileWidth = 112.0;

  @override
  ConsumerState<TsukiExploreScreen> createState() => _TsukiExploreState();
}

class _TsukiExploreState extends ConsumerState<TsukiExploreScreen>
    with ExploreAwake {
  static const _upcoming = TsukiExploreScreen._upcoming;
  static const _decade = TsukiExploreScreen._decade;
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

  static Object _key(GameResult r) => r.id;

  Future<void> _renew() => renew(
    () => [
      for (final f in const [_upcoming, _decade])
        ref.read(tsukiShelfProvider(f).future),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    ref.watchLive(todayProvider);
    final now = ref.read(clockProvider)();
    // Their shapes until Explorar is first seen.
    AsyncValue<List<GameResult>> ask(GameFilters? f) => awake
        ? ref.watchLive(tsukiShelfProvider(f))
        : const AsyncLoading<List<GameResult>>();
    // Only what isn't in the library yet.
    final known = ref.watchLive(exploreKnownProvider).world;
    List<GameResult> fresh(Iterable<GameResult>? came) => [
      for (final r in came ?? const <GameResult>[])
        if (!known(r)) r,
    ];
    final once = this.once(known);
    // Its own: what's like one of the stars most liked, and the
    // constellation most crossed.
    final liked = ref.watchLive(tsukiExploreLikedProvider);
    final genre = ref.watchLive(tsukiTopGenreProvider);
    // First, while it lasts: what goes with the time of the year.
    final festivity = ref.watchLive(festivityProvider);
    Widget icon(IconData icon) => ExploreIcon(icon, color: AppColors.seron);
    // (id, what leads its name, title, filters for "Ver todo", whether there
    // is one).
    final rows = <(String, Widget, String, GameFilters?, bool)>[
      if (festivity != null)
        (
          'festivity:${festivity.name}',
          FestivityGlyph(festivity, color: AppColors.seron),
          l.explorePlayOn(festivityName(l, festivity)),
          GameFilters(festivity: festivity),
          true,
        ),
      (
        'top',
        icon(Icons.leaderboard_rounded),
        l.exploreTopYear(TsukiExploreScreen._ranked),
        null,
        true,
      ),
      if (liked != null)
        (
          'liked:${liked.igdbId}',
          const SizedBox.shrink(),
          l.exploreBecause(liked.title),
          null,
          false,
        ),
      (
        'upcoming',
        icon(Icons.event_rounded),
        l.exploreUpcomingWorlds,
        _upcoming,
        true,
      ),
      (
        'decade',
        icon(Icons.workspace_premium_rounded),
        l.exploreDecadeBest,
        _decade,
        true,
      ),
      if (genre != null)
        (
          'genre:$genre',
          icon(Icons.auto_awesome_motion_rounded),
          l.exploreBestOf(l.genre(genre)),
          GameFilters(genre: genre, sort: GameSort.rating),
          true,
        ),
      // The Controller's own consoles.
      for (final f in ref.watchLive(exploreFamiliesProvider))
        (
          'family:${f.name}',
          icon(Icons.sports_esports_rounded),
          l.exploreOn(f.label),
          GameFilters(
            families: {f},
            era: GameEra.y2020s,
            sort: GameSort.popular,
          ),
          true,
        ),
      (
        'classics',
        icon(Icons.history_edu_rounded),
        l.exploreClassics,
        TsukiExploreScreen._classics,
        true,
      ),
    ];
    final asked = [
      for (final (_, _, _, filters, more) in rows)
        more
            ? ask(filters)
            : awake
            ? ref.watchLive(tsukiSimilarShelfProvider(liked!.igdbId))
            : const AsyncLoading<List<GameResult>>(),
    ];
    // Nothing came at all (offline, the backend asleep): one notice, not
    // a screen of empty rows.
    final failed = asked.every(
      (a) => a.hasError && !a.isLoading && !a.hasValue,
    );

    // The large cards: this year's past the ranking (which comes whole,
    // right under them); with too few left, the decade's best too.
    final yearly = [ask(null), ask(_decade)];
    final year = together(yearly);
    final waiting =
        yearly.any((a) => a.isLoading) && year.any((came) => came == null);
    once.only({#featured, for (final r in rows) r.$1});
    final ranked = once.share(
      'top',
      (year[0] ?? const []).take(TsukiExploreScreen._ranked).toList(),
      _key,
      whole: true,
    );
    final rest = fresh(year[0]?.skip(TsukiExploreScreen._ranked));
    final featured = waiting
        ? const <GameResult>[]
        : once.share(
            #featured,
            [
              ...rest,
              if (rest.length < TsukiExploreScreen._featured) ...fresh(year[1]),
            ],
            _key,
            most: TsukiExploreScreen._featured,
            least: 1,
          );
    final yearContent = [for (final y in year) contentOf(y, _key)];

    final shelves = <Widget>[];
    for (final (i, (id, lead, title, filters, more)) in rows.indexed) {
      final a = asked[i];
      // The decade's come after the large cards have taken theirs.
      final (came, coming) = switch (id) {
        'top' => (year[0], a.isLoading && year[0] == null),
        'decade' => (year[1], waiting),
        _ => (a.value, a.isLoading && !a.hasValue),
      };
      final upcoming = id == 'upcoming';
      final soon = {
        if (upcoming)
          for (final r in came ?? const <GameResult>[])
            _key(r): Coming(
              r.releaseDate,
              year: r.year,
              precision: r.precision,
              now: now,
            ),
      };
      List<GameResult> bySoonest(List<GameResult> all) =>
          all..sort((a, b) => soon[_key(a)]!.compareTo(soon[_key(b)]!));
      final items = coming
          ? const <GameResult>[]
          : id == 'top'
          ? ranked
          : once.share(id, [
              for (final r in upcoming ? bySoonest(fresh(came)) : fresh(came))
                if (!(soon[_key(r)]?.gone ?? false)) r,
            ], _key);
      // A row that failed or came empty is left out.
      final none = !coming && items.isEmpty;
      shelves.add(
        keep(
          id,
          [coming, items, title, if (upcoming) ref.read(todayProvider)],
          () => ExploreRow(
            key: ValueKey(id),
            shelf: none
                ? null
                : ExploreShelf(
                    storageKey: 'tsuki:explorar:$id',
                    content: contentOf(came, _key),
                    title: title,
                    onMore: coming || !more ? null : () => _more(filters),
                    moreLabel: l.movieShelfSeeAll,
                    accent: AppColors.seron,
                    lead: lead,
                    header: more ? null : _LikedHeader(liked!),
                    count: coming ? null : items.length,
                    tileWidth: upcoming ? ComingCard.width : _tileWidth,
                    pictureHeight: _tileWidth / kCoverAspect,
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
                        pictureHeight: _tileWidth / kCoverAspect,
                        child: ResultTile(result: items[k]),
                      ),
                      'upcoming' => _Coming(
                        items[k],
                        soon[_key(items[k])]!,
                        now,
                      ),
                      _ => ResultTile(result: items[k]),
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
              error: asked.first.error!,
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
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          sliver: SliverToBoxAdapter(
            child: SurpriseDoor(
              detail: l.surpriseWorlds,
              onTap: () => _surprise(context, ref),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: keep(
            #featured,
            [waiting, featured, yearContent],
            () => _Featured(
              featured,
              waiting: waiting,
              content: Object.hashAll(yearContent),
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
          key: const PageStorageKey('tsuki:explorar'),
          physics: const AlwaysScrollableScrollPhysics(),
          scrollCacheExtent: ahead,
          slivers: slivers,
        ),
      ),
    );
  }

  static const _comingCover = ComingCard.coverWidth / kCoverAspect;
  static final _comingHeight = ComingCard.height(_comingCover);
}

/// The large cards: a scene of each when it comes (asked once per world),
/// its cover's dusk meanwhile.
class _Featured extends StatelessWidget {
  const _Featured(this.items, {required this.waiting, required this.content});
  final List<GameResult> items;

  /// Still coming: their shape meanwhile.
  final bool waiting;
  final Object content;

  @override
  Widget build(BuildContext context) {
    if (!waiting && items.isEmpty) return const SizedBox.shrink();
    return ExploreHero(
      count: waiting ? null : items.length,
      content: content,
      accent: AppColors.seron,
      itemBuilder: (context, i) => _Card(items[i]),
    );
  }
}

/// Where a world stands in the library, in a card's corner.
class _Mark extends StatelessWidget {
  const _Mark(this.status);
  final GameStatus status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.vacio.withValues(alpha: 0.7),
      border: Border.all(color: status.color),
    ),
    child: Icon(status.icon, size: 12, color: status.color),
  );
}

class _Card extends ConsumerWidget {
  const _Card(this.r);
  final GameResult r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watchLive(
      libraryByIgdbProvider.select((all) => all[r.id]),
    );
    final rating = r.rating;
    final art = r.screenshots.isNotEmpty
        ? GameResult.screenshotUrl(r.screenshots.first, size: 't_720p')
        : ref.watch(tsukiSceneProvider(r.id)).value;
    void open() => showResultSheet(context, r);
    return ExploreHeroCard(
      art: art,
      cover: ResultCover(result: r, width: 58),
      title: r.name,
      mark: owned == null ? null : _Mark(owned.status),
      semantics: [
        r.name,
        if (r.year != null) '${r.year}',
        if (rating != null && rating > 0) formatPercent(rating),
        if (owned != null) l.status(owned.status),
      ].join(', '),
      meta: _metaOf(l, r),
      colors: const [AppColors.nebulosa, AppColors.vacio],
      onTap: open,
      onHold: (from, finger) => holdGameResult(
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

/// The day or the year, the rating and the consoles, under a card's name.
List<Widget> _metaOf(AppLocalizations l, GameResult r) {
  final families = PlatformFamily.ofAll(r.platforms);
  return [
    if (releaseLine(r.year, r.releaseDate, precision: r.precision)
        case final line?)
      ExploreMeta(line, icon: Icons.event_rounded),
    if (r.rating case final rating? when rating > 0)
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
  ];
}

/// A world still to come, with its day.
class _Coming extends ConsumerWidget {
  const _Coming(this.r, this.when, this.now);
  final GameResult r;
  final Coming when;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final owned = ref.watchLive(
      libraryByIgdbProvider.select((all) => all[r.id]),
    );
    void open() => showResultSheet(context, r);
    return ComingCard(
      cover: ResultCover(result: r, width: ComingCard.coverWidth),
      title: r.name,
      day: when.line(l, now),
      countdown: when.countdown(l),
      mark: owned == null ? null : _Mark(owned.status),
      onTap: open,
      onHold: (from, finger) => holdGameResult(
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

/// What "Porque te gustó" starts from, a scene of it behind.
class _LikedHeader extends ConsumerWidget {
  const _LikedHeader(this.liked);
  final LikedWorld liked;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LikedBanner(
    title: liked.title,
    cover: ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: SizedBox(
        width: 46,
        height: 46 / kCoverAspect,
        child: CoverImage(
          url: liked.coverUrl,
          width: 46,
          height: 46 / kCoverAspect,
        ),
      ),
    ),
    art: ref.watch(tsukiSceneProvider(liked.igdbId)).value,
    onTap: () => context.push('/juego/${liked.id}'),
  );
}

/// "Sorpréndeme": a world of a genre liked, not yet in the library.
void _surprise(BuildContext context, WidgetRef ref) {
  final l = context.l;
  final surprises = ref.read(tsukiSurprisesProvider);
  showSurprise(
    context,
    again: l.surpriseAgainWorld,
    keep: l.status(GameStatus.pendiente),
    keepIcon: GameStatus.pendiente.icon,
    next: () async {
      final found = await surprises.next();
      if (found == null) return null;
      final (title: r, :genre) = found;
      return SurpriseFind(
        title: r.name,
        reason: genre == null ? l.surpriseLuck : l.tonightGenre(l.genre(genre)),
        meta: _metaOf(l, r),
        art: r.screenshots.isEmpty
            ? null
            : GameResult.screenshotUrl(r.screenshots.first, size: 't_720p'),
        coverUrl: r.coverUrl(),
        cover: (width) => ResultCover(result: r, width: width, named: true),
        kept: (ref) =>
            ref.watch(libraryByIgdbProvider.select((all) => all[r.id])) != null,
        open: (context) => showResultSheet(context, r),
        keep: (context) async {
          final actions = ref.read(libraryActionsProvider);
          final game = await actions.addFromResult(
            r,
            status: GameStatus.pendiente,
          );
          if (!context.mounted) return;
          showGlassSnack(
            context,
            game.title,
            detail: l.statusLore(GameStatus.pendiente),
            icon: GameStatus.pendiente.icon,
            action: l.undo,
            onAction: () => actions.delete(game),
          );
        },
      );
    },
  );
}
