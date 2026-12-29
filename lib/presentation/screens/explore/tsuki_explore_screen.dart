import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/logic/festivity.dart';
import '../../../domain/logic/set_aside.dart';
import '../../../domain/logic/tonight.dart' show DayPart, dayPartOf;
import '../../../domain/entities/game_filters.dart';
import '../../../domain/entities/game_result.dart';
import '../../../l10n/l10n.dart';
import '../../navigation/app_shell.dart' show navBarClearance, searchTab;
import '../../navigation/router.dart' show branchKeys;
import '../../state/aside_providers.dart';
import '../../state/explore_providers.dart';
import '../../state/library_providers.dart'
    show hourTurnProvider, clockProvider, libraryActionsProvider, todayProvider;
import '../../state/live_watch.dart';
import '../../state/season_providers.dart';
import '../../state/search_providers.dart'
    show
        libraryByIgdbProvider,
        gameFiltersProvider,
        searchTextProvider,
        trendingProvider;
import '../../widgets/arrive.dart' show AheadOfScroll;
import '../../widgets/explore/aside_list.dart';
import '../../widgets/explore/explore_parts.dart';
import '../../widgets/explore/hero_sky.dart';
import '../../widgets/library/tonight_card.dart' show dayPartName;
import '../../widgets/explore/explore_shapes.dart';
import '../../widgets/explore/surprise.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/game/platform_icons.dart' show PlatformGlyph;
import '../../widgets/glass/glass_controls.dart' show showGlassSnack;
import '../../widgets/search/refine.dart' show KindItem, KindSwitch;
import '../../widgets/search/search_header.dart';
import '../../widgets/search/search_trouble_notice.dart';
import '../../widgets/season/festivity_glyph.dart';
import '../../widgets/sliver_swap.dart';
import '../search/result_sheet.dart';
import '../search/search_screen.dart'
    show ResultCover, ResultTile, holdGameResult;

/// Tsuki's Explorar: a star that brings a world by luck, some of this
/// year's in large cards, then rows to wander through (what goes with the
/// time of the year, the year's ranking, what's coming, the decade's best,
/// the Controller's own consoles, the classics), all of it or only what's
/// on one of their consoles. What's already in the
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

  /// The best known of those over in an evening.
  static const _tonight = GameFilters(short: true, sort: GameSort.popular);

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

  static AsideTitle _asideOf(GameResult r) =>
      AsideTitle(id: r.id, title: r.name, art: r.coverId);

  void _aside(GameResult r) =>
      putAside(context, ref, Ambiente.tsuki, _asideOf(r));

  /// [filters], only of what's on [lens].
  static GameFilters _on(PlatformFamily? lens, GameFilters filters) =>
      lens == null ? filters : filters.copyWith(families: {lens});

  Future<void> _renew() {
    final lens = ref.read(tsukiLensProvider);
    return renew(
      () => [
        for (final f in const [_upcoming, _decade])
          ref.read(tsukiShelfProvider(_on(lens, f)).future),
      ],
    );
  }

  /// Each row [lens] shows, from the top: its id, what leads its name, its
  /// name, and what it asks (nothing: the ranking of all, or what's like the
  /// one liked).
  List<(String, Widget, String, GameFilters?)> _rows(
    PlatformFamily? lens, {
    required Festivity? festivity,
    required LikedWorld? liked,
    required String? genre,
    required List<PlatformFamily> families,
    required DayPart part,
  }) {
    final l = context.l;
    Widget icon(IconData icon) => ExploreIcon(icon, color: AppColors.seron);
    return [
      // First, while it lasts: what goes with the time of the year.
      if (festivity != null)
        (
          'festivity:${festivity.name}',
          FestivityGlyph(festivity, color: AppColors.seron),
          l.explorePlayOn(festivityName(l, festivity)),
          _on(lens, GameFilters(festivity: festivity)),
        ),
      (
        'top',
        icon(Icons.leaderboard_rounded),
        lens == null
            ? l.exploreTopYear(TsukiExploreScreen._ranked)
            : l.exploreTopOn(TsukiExploreScreen._ranked, lens.label),
        lens == null ? null : mostPlayedOn(lens),
      ),
      if (dayPartName(l, part) case (final name, final mark))
        ('tonight', icon(mark), name, _on(lens, TsukiExploreScreen._tonight)),
      if (liked != null)
        (
          'liked:${liked.igdbId}',
          const SizedBox.shrink(),
          l.exploreBecause(liked.title),
          null,
        ),
      (
        'upcoming',
        icon(Icons.event_rounded),
        l.exploreUpcomingWorlds,
        _on(lens, _upcoming),
      ),
      (
        'decade',
        icon(Icons.workspace_premium_rounded),
        l.exploreDecadeBest,
        _on(lens, _decade),
      ),
      if (genre != null)
        (
          'genre:$genre',
          icon(Icons.auto_awesome_motion_rounded),
          l.exploreBestOf(l.genre(genre)),
          _on(lens, GameFilters(genre: genre, sort: GameSort.rating)),
        ),
      if (lens == null)
        // The Controller's own consoles.
        for (final f in families)
          (
            'family:${f.name}',
            icon(Icons.sports_esports_rounded),
            l.exploreOn(f.label),
            mostPlayedOn(f),
          )
      else
        (
          'tens',
          icon(Icons.auto_awesome_rounded),
          l.exploreTensBest,
          _on(
            lens,
            const GameFilters(era: GameEra.y2010s, sort: GameSort.rating),
          ),
        ),
      (
        'classics',
        icon(Icons.history_edu_rounded),
        l.exploreClassics,
        _on(lens, TsukiExploreScreen._classics),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final top = MediaQuery.paddingOf(context).top;
    ref.watchLive(todayProvider);
    final now = ref.read(clockProvider)();
    ref.watchLive(hourTurnProvider);
    final families = ref.watchLive(exploreFamiliesProvider);
    final lens = ref.watchLive(tsukiLensProvider);
    // Their shapes until Explorar is first seen.
    AsyncValue<List<GameResult>> ask(GameFilters f) => awake
        ? ref.watchLive(tsukiShelfProvider(f))
        : const AsyncLoading<List<GameResult>>();
    AsyncValue<List<GameResult>> ranking() => awake
        ? ref.watchLive(tsukiRankingProvider(lens))
        : const AsyncLoading<List<GameResult>>();
    // Only what isn't in the library yet, nor put aside.
    final known = ref.watchLive(exploreKnownProvider).world;
    final aside = ref.watchLive(asideProvider(Ambiente.tsuki));
    List<GameResult> fresh(Iterable<GameResult>? came) => [
      for (final r in came ?? const <GameResult>[])
        if (!known(r) && !leftOut(aside, r.id)) r,
    ];
    // What's put aside goes once each has its place: the others keep theirs.
    List<GameResult> kept(List<GameResult> dealt) => [
      for (final r in dealt)
        if (!aside.has(r.id)) r,
    ];
    final once = this.once((known, lens), aside);
    // Its own: what's like one of the stars most liked, and the
    // constellation most crossed.
    final liked = ref.watchLive(tsukiExploreLikedProvider);
    final rows = _rows(
      lens,
      festivity: ref.watchLive(festivityProvider),
      liked: liked,
      genre: ref.watchLive(tsukiTopGenreProvider),
      families: families,
      part: dayPartOf(now),
    );
    final asked = [
      for (final (id, _, _, filters) in rows)
        if (id == 'top')
          ranking()
        else if (filters != null)
          ask(filters)
        else
          awake
              ? ref.watchLive(tsukiSimilarShelfProvider(liked!.igdbId))
              : const AsyncLoading<List<GameResult>>(),
    ];
    // Nothing came at all (offline, the backend asleep): one notice, not
    // a screen of empty rows.
    final failed = asked.every(
      (a) => a.hasError && !a.isLoading && !a.hasValue,
    );

    // The large cards: the ranking's past its first ones (which come whole,
    // right under them) and, with too few left or once pulled down, the
    // decade's best too.
    final yearly = [ranking(), ask(_on(lens, _decade))];
    final (year, round) = together(lens ?? #all, yearly);
    final waiting =
        yearly.any((a) => a.isLoading) && year.any((came) => came == null);
    once.only({#featured, for (final r in rows) r.$1});
    final places = once.share(
      'top',
      (year[0] ?? const []).take(TsukiExploreScreen._ranked).toList(),
      _key,
      whole: true,
    );
    final placeOf = {for (final (i, r) in places.indexed) r.id: i + 1};
    // Its place is its place: one put aside leaves the others theirs.
    final ranked = kept(places);
    final rest = fresh(year[0]?.skip(TsukiExploreScreen._ranked));
    final featured = waiting
        ? const <GameResult>[]
        : kept(
            once.share(
              #featured,
              [
                // Not all of the decade's: its own row is left with enough.
                if (round > 0)
                  ...fresh(year[1]).take(TsukiExploreScreen._featured),
                ...rest,
                if (round == 0 && rest.length < TsukiExploreScreen._featured)
                  ...fresh(year[1]),
              ],
              _key,
              most: TsukiExploreScreen._featured,
              least: 1,
            ),
          );
    final yearContent = [for (final y in year) contentOf(y, _key)];

    // Another lens' rows are others.
    String own(String id) => lens == null ? id : '${lens.name}/$id';
    final shelves = <Widget>[];
    for (final (i, (id, lead, title, filters)) in rows.indexed) {
      final a = asked[i];
      final fromLiked = id.startsWith('liked:');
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
          : kept(
              once.share(id, [
                for (final r in upcoming ? bySoonest(fresh(came)) : fresh(came))
                  if (!(soon[_key(r)]?.gone ?? false) &&
                      // What's like it may be on other consoles only.
                      (!fromLiked ||
                          lens == null ||
                          PlatformFamily.ofAll(r.platforms).contains(lens)))
                    r,
              ], _key),
            );
      // A row that failed or came empty is left out.
      final none = !coming && items.isEmpty;
      shelves.add(
        keep(
          own(id),
          [coming, items, title, if (upcoming) ref.read(todayProvider)],
          () => ExploreRow(
            key: ValueKey(own(id)),
            shelf: none
                ? null
                : ExploreShelf(
                    storageKey: 'tsuki:explorar:${own(id)}',
                    content: contentOf(came, _key),
                    idOf: coming ? null : (k) => _key(items[k]),
                    title: title,
                    detail: id != 'tonight'
                        ? null
                        : l.exploreTonightWorlds(GameFilters.shortHours),
                    onMore: coming || fromLiked ? null : () => _more(filters),
                    moreLabel: l.movieShelfSeeAll,
                    accent: AppColors.seron,
                    lead: lead,
                    header: fromLiked ? _LikedHeader(liked!) : null,
                    count: coming ? null : items.length,
                    tileWidth: upcoming ? ComingCard.width : _tileWidth,
                    pictureHeight: _tileWidth / kCoverAspect,
                    height: upcoming ? _comingHeight : null,
                    waitingTile: upcoming
                        ? (_) => ComingCard.waiting(_comingCover)
                        : null,
                    widthOf: id == 'top'
                        ? (k) => RankedTile.width(
                            coming ? k + 1 : placeOf[items[k].id]!,
                            _tileWidth,
                          )
                        : null,
                    itemBuilder: (context, k) {
                      final r = items[k];
                      final tile = ResultTile(
                        result: r,
                        timed: id == 'tonight',
                        onAside: () => _aside(r),
                      );
                      return switch (id) {
                        'top' => RankedTile(
                          rank: placeOf[r.id]!,
                          pictureHeight: _tileWidth / kCoverAspect,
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
        sliver: SliverToBoxAdapter(
          child: SearchHeader(
            title: l.navExplore,
            look: SearchHeaderLook.tsuki,
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.md,
        ),
        sliver: SliverToBoxAdapter(
          child: KindSwitch<PlatformFamily?>(
            accent: AppColors.seron,
            value: lens,
            onChanged: ref.read(tsukiLensProvider.notifier).set,
            items: [
              KindItem(null, l.movieKindAll, Icons.auto_awesome_mosaic_rounded),
              for (final f in families)
                KindItem.drawn(
                  f,
                  f.label,
                  (size, color) => PlatformGlyph(f, size: size, color: color),
                ),
            ],
          ),
        ),
      ),
      SliverSwap(
        id: lens ?? #all,
        sliver: SliverMainAxisGroup(
          slivers: [
            if (failed)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                sliver: SliverToBoxAdapter(
                  child: SearchTroubleNotice(
                    error: asked.first.error!,
                    onRetry: () {
                      ref.invalidate(trendingProvider);
                      ref.invalidate(tsukiRankingProvider);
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
                    detail: lens == null
                        ? l.surpriseWorlds
                        : l.surpriseWorldOn(lens.label),
                    onTap: () => _surprise(context, ref, lens),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: keep(
                  own('featured'),
                  [waiting, featured, yearContent],
                  () => _Featured(
                    featured,
                    waiting: waiting,
                    content: Object.hashAll(yearContent),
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
          world: Ambiente.tsuki,
          cover: (t, width) => ResultCover(
            result: GameResult(id: t.id, name: t.title, coverId: t.art),
            width: width,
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
            key: const PageStorageKey('tsuki:explorar'),
            physics: const AlwaysScrollableScrollPhysics(),
            scrollCacheExtent: ahead,
            slivers: slivers,
          ),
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
  const _Featured(
    this.items, {
    required this.waiting,
    required this.content,
    required this.onAside,
  });
  final void Function(GameResult) onAside;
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
      idOf: (i) => items[i].id,
      itemBuilder: (context, i) =>
          _Card(items[i], onAside: () => onAside(items[i])),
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
  const _Card(this.r, {required this.onAside});
  final VoidCallback onAside;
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
        onAside: onAside,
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
  const _Coming(this.r, this.when, this.now, {required this.onAside});
  final VoidCallback onAside;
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
        onAside: onAside,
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

/// "Sorpréndeme": a world of a genre liked, not yet in the library, on
/// [lens] if there's one.
void _surprise(BuildContext context, WidgetRef ref, PlatformFamily? lens) {
  final l = context.l;
  final surprises = ref.read(tsukiSurprisesProvider(lens));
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
        aside: (context) => putAside(
          context,
          ref,
          Ambiente.tsuki,
          _TsukiExploreState._asideOf(r),
        ),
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
