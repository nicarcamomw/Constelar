import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/live_watch.dart';
import '../../widgets/explore/aside_list.dart' show asideIcon;
import '../../widgets/sliver_fade.dart';
import '../../widgets/library/status_arc.dart';
import '../../widgets/arrive.dart';
import '../../widgets/sliver_by_width.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/game_result.dart';
import '../../state/library_providers.dart';
import '../../navigation/app_shell.dart';
import '../../state/own_first_providers.dart';
import '../../state/search_providers.dart';
import '../../widgets/game/game_visuals.dart';
import '../../widgets/game/platform_icons.dart';
import '../../../domain/entities/game_filters.dart';
import '../../../domain/logic/own_first.dart' show answers;
import '../../../domain/logic/search_intent.dart';
import '../sunny/movies/movie_grid.dart'
    show PagedGrid, PosterSkeleton, posterColumns;
import 'game_hero_card.dart';
import 'search_filters.dart';
import '../../state/explore_providers.dart' show exploreFamiliesProvider;
import '../../state/search_doors_providers.dart';
import '../../widgets/game/genre_icons.dart' show genreIcon;
import '../../widgets/search/doors.dart';
import '../../widgets/sky/asobi_sky.dart' show constellationHue;
import '../../widgets/search/refine.dart'
    show FieldWithFilters, KindItem, KindSwitch, SearchSquare;
import '../../widgets/search/history_sheet.dart';
import '../../widgets/search/search_header.dart';
import '../../state/search_history_providers.dart';
import '../../../domain/ambiente/ambiente.dart';
import '../../../domain/catalog/platform_family.dart';
import '../../widgets/glass/glass_controls.dart';
import 'result_sheet.dart';
import '../../../l10n/l10n.dart';
import '../../widgets/pressable.dart';
import '../../widgets/search/corrected_line.dart';
import '../../widgets/search/intent_line.dart';
import '../../widgets/search/nothing_found.dart';
import '../../widgets/search/own_found.dart';
import '../../widgets/search/recent_panel.dart';
import '../../widgets/search/stuck_field.dart';
import '../../widgets/season/festivity_glyph.dart' show festivityName;
import '../../state/season_providers.dart';
import '../../state/ambiente_providers.dart' show ambienteActionsProvider;
import '../../state/movie_providers.dart' show movieSearchTextProvider;
import '../sunny/movies/movie_search_screen.dart' show movieIntentLabel;
import '../../widgets/cover_glow.dart';
import '../../widgets/search/search_trouble_notice.dart';

/// Buscar: any game in IGDB, one tap from the library.
///
/// Typing only rebuilds the field: the grid follows the search itself,
/// which changes once the fingers pause. While the next results come, the
/// last ones stay, dimmed, instead of the grid blinking away.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  /// The field's: the header's diamond lights while it's typed in.
  final _focus = FocusNode();
  final _field = GlobalKey();

  /// Something else is shown, or about to be: from its start, however far
  /// down the last was.
  void _bringUp() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) StuckField.bringUp(_field);
  });

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(gameFeedProvider);
    final browsing = feed.query.isNotEmpty || !feed.filters.isEmpty;
    final top = MediaQuery.paddingOf(context).top;
    ref.listen(gameFeedProvider, (was, now) {
      if (was != now) _bringUp();
    });
    final empty = ref.watch(searchTextProvider.select((t) => t.isEmpty));
    final queries =
        ref.watchLive(gameRecentSearchesProvider).value ?? const <String>[];

    return CustomScrollView(
      // Its own place kept: back from the other ambiente, it's where it
      // was left.
      key: const PageStorageKey('tsuki:buscar'),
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
            // As Sunny's, in Tsuki's night.
            child: SearchHeader(
              title: context.l.navSearch,
              focus: _focus,
              look: SearchHeaderLook.tsuki,
            ),
          ),
        ),
        // The filters beside the field, as a square: the results start
        // higher up. Under it, only the filters that are on.
        StuckField(
          key: _field,
          child: FieldWithFilters(
            field: _SearchField(focus: _focus),
            trailing: const [SearchFilterBar(square: true), _HistorySquare()],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                const _Consoles(),
                const SearchFilterBar(),
                RecentPanel(
                  ambiente: Ambiente.tsuki,
                  accent: AppColors.seron,
                  focus: _focus,
                  empty: empty,
                  queries: queries,
                  onQuery: ref.read(searchPickProvider.notifier).pick,
                  onOpen: (t) => _openSeen(context, ref, t),
                  onShown: _bringUp,
                ),
                const OwnFound(Ambiente.tsuki),
              ],
            ),
          ),
        ),
        _Trending(key: const ValueKey(#trending), hidden: browsing),
        if (browsing) SliverFadeIn(from: 0.3, sliver: _Browse(feed: feed)),
      ],
    );
  }
}

/// What shines this year: the screen before any word or filter.
///
/// It stays built while a search shows, out of sight (no room, no ticking,
/// no heroes): the field cleared, it's simply there again, not made anew in
/// one frame. Hiding or showing it builds nothing in it.
class _Trending extends ConsumerStatefulWidget {
  const _Trending({super.key, required this.hidden});

  final bool hidden;

  @override
  ConsumerState<_Trending> createState() => _TrendingState();
}

class _TrendingState extends ConsumerState<_Trending> {
  final _arrival = ArrivalWindow();

  /// Where the list begins, under the doors.
  final _list = GlobalKey();

  /// The last list shown, kept on screen while the next one comes.
  List<GameResult>? _shown;

  /// What it shows, made again only when that changes (not when it's
  /// hidden or shown).
  Widget? _made;
  Object? _madeFrom;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _made = null;
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watchLive(trendingProvider);
    final consoles = ref.watchLive(searchConsolesProvider);
    final from = (results, consoles);
    if (_made == null || _madeFrom != from) {
      _madeFrom = from;
      _made = SliverMainAxisGroup(
        slivers: _slivers(context, results, consoles),
      );
    }
    final hidden = widget.hidden;
    goToSearchList(ref, Ambiente.tsuki, _list, there: !hidden);
    return SliverOffstage(
      offstage: hidden,
      sliver: TickerMode(
        enabled: !hidden,
        child: HeroMode(
          enabled: !hidden,
          child: SliverFadeIn(away: hidden, from: 0.3, sliver: _made!),
        ),
      ),
    );
  }

  List<Widget> _slivers(
    BuildContext context,
    AsyncValue<List<GameResult>> results,
    bool consoles,
  ) {
    final fresh = switch (results) {
      AsyncData(:final value) when !results.isLoading => value,
      _ => null,
    };
    if (fresh != null) _shown = fresh;
    final stale = fresh == null && results.isLoading ? _shown : null;
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FestiveWay(),
              const _Doors(),
              KeyedSubtree(
                key: _list,
                child: SectionLabel(context.l.searchTrending),
              ),
              SizedBox(
                height: 2,
                child: stale == null
                    ? null
                    : const LinearProgressIndicator(
                        minHeight: 2,
                        color: AppColors.seron,
                        backgroundColor: Colors.transparent,
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
      // The same sliver dimmed or not: it eases between them.
      if (stale != null && stale.isNotEmpty)
        SliverFadeIn(
          key: const ValueKey(#trendingGrid),
          dim: true,
          sliver: _grid(context, stale, consoles),
        )
      else
        ...switch (results) {
          AsyncData(:final value) => [
            SliverFadeIn(
              key: const ValueKey(#trendingGrid),
              sliver: _grid(context, value, consoles),
            ),
          ],
          AsyncError(:final error) => [
            _message(context, _SearchError(error: error, onRetry: _retry)),
          ],
          _ => [const PosterSkeleton(aspect: kCoverAspect, waking: true)],
        },
    ];
  }

  void _retry() {
    ref.invalidate(trendingProvider);
  }

  Widget _message(BuildContext context, Widget child) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.xxl,
      AppSpacing.page,
      navBarClearance(context),
    ),
    sliver: SliverToBoxAdapter(child: FadeInOnMount(child: child)),
  );

  Widget _grid(BuildContext context, List<GameResult> games, bool consoles) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        navBarClearance(context),
      ),
      // Each tile is as tall as its cover plus the line of its year, at
      // whatever text size the phone uses. More columns on a tablet.
      sliver: SliverByWidth(
        builder: (context, w) {
          final cols = posterColumns(w);
          final scale = MediaQuery.textScalerOf(context);
          final tile = (w - (cols - 1) * AppSpacing.md) / cols;
          final extent =
              tile / kCoverAspect +
              AppSpacing.sm +
              scale.scale(AppFontSize.caption) * 1.5 +
              4;
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: AppSpacing.lg,
              crossAxisSpacing: AppSpacing.md,
              mainAxisExtent: extent,
            ),
            itemCount: games.length,
            itemBuilder: (context, i) {
              // Only the first screenful of each search arrives with a
              // flourish; tiles scrolled back to are simply there.
              return Arrive(
                key: ValueKey(games[i].id),
                play: _arrival.open(games.first.id) && i < 12,
                delay: Duration(milliseconds: i * 35),
                grow: 0.94,
                child: ResultTile(result: games[i], consoles: consoles),
              );
            },
          );
        },
      ),
    );
  }
}

/// The search field on its own: a letter rebuilds only this.
class _SearchField extends ConsumerStatefulWidget {
  const _SearchField({required this.focus});
  final FocusNode focus;

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  // Made in initState, not lazily: a lazy one could first be touched in
  // dispose, when ref is gone.
  late final TextEditingController _controller;
  FocusNode get _focus => widget.focus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchTextProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final empty = ref.watch(searchTextProvider.select((t) => t.isEmpty));
    ref.listen(searchFocusProvider, (_, asked) {
      if (asked.$2 == Ambiente.tsuki) _focus.requestFocus();
    });
    final text = ref.read(searchTextProvider.notifier);
    // Words set from elsewhere (a link shared from another app): into the
    // field.
    ref.listen(searchTextProvider, (_, t) {
      if (_controller.text == t) return;
      _controller.value = TextEditingValue(
        text: t,
        selection: TextSelection.collapsed(offset: t.length),
      );
    });
    ref.listen(searchPickProvider, (_, q) {
      if (q == null) return;
      _controller.text = q;
      _controller.selection = TextSelection.collapsed(offset: q.length);
      text.setNow(q);
    });
    return GlassTextField(
      controller: _controller,
      focusNode: _focus,
      hint: context.l.gameName,
      // A name longer than the field is made smaller, not cut.
      glow: AppColors.seron,
      icon: Icons.travel_explore_rounded,
      textInputAction: TextInputAction.search,
      textCapitalization: TextCapitalization.none,
      onChanged: text.set,
      onSubmitted: (q) {
        text.setNow(q);
        rememberGameSearch(ref, q);
      },
      suffix: empty
          ? null
          : IconButton(
              tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
              icon: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.lunaFaint,
              ),
              onPressed: () {
                _controller.clear();
                text.setNow('');
                // Cleared to type something else.
                _focus.requestFocus();
              },
            ),
    );
  }
}

/// A cover held: the half moon around it ([from]), where to keep [result]
/// or go to its page ([open]). [onKept] as it's kept; [onAside], if it can
/// be put aside, as it is (one already kept can't).
void holdGameResult(
  BuildContext context,
  WidgetRef ref,
  GameResult result, {
  required Rect from,
  required ArcFinger finger,
  required VoidCallback open,
  VoidCallback? onKept,
  VoidCallback? onAside,
}) {
  final owned = ref.read(libraryByIgdbProvider)[result.id];
  final l = context.l;
  final statuses = [
    for (final s in const [
      GameStatus.pendiente,
      GameStatus.jugando,
      GameStatus.terminado,
      GameStatus.completo,
      GameStatus.abandonado,
    ])
      // Dropping it is only for one already kept.
      if (owned != null || s != GameStatus.abandonado) s,
  ];
  final actions = ref.read(libraryActionsProvider);
  showStatusArc(
    context,
    from: from,
    finger: finger,
    accent: AppColors.seron,
    cover: ResultCover(result: result, width: from.width),
    options: [
      for (final s in statuses)
        ArcOption(
          icon: s.icon,
          color: s.color,
          label: l.status(s),
          current: owned?.status == s,
        ),
      ArcOption(
        icon: Icons.arrow_forward_rounded,
        color: AppColors.lunaDim,
        label: l.movieOpen,
        flies: false,
      ),
      if (owned == null && onAside != null)
        ArcOption(
          icon: asideIcon,
          color: AppColors.lunaDim,
          label: l.asideAction,
        ),
    ],
    onPick: (i) async {
      if (i > statuses.length) return onAside!();
      if (i == statuses.length) {
        // Its tile may be gone by now (new answers came meanwhile).
        if (context.mounted) open();
        return;
      }
      final status = statuses[i];
      if (owned != null) {
        if (owned.status != status) await actions.setStatus(owned, status);
        return;
      }
      onKept?.call();
      final game = await actions.addFromResult(result, status: status);
      if (!context.mounted) return;
      showGlassSnack(
        context,
        game.title,
        detail: l.statusLore(status),
        icon: status.icon,
        action: l.undo,
        onAction: () => actions.delete(game),
      );
    },
  );
}

/// A poster in the grid, with no title under it (the cover says it): the
/// year and the consoles it's on. A check if already yours.
class ResultTile extends ConsumerWidget {
  const ResultTile({
    super.key,
    required this.result,
    this.consoles = true,
    this.onOpen,
    this.onAside,
    this.timed = false,
  });
  final GameResult result;

  /// How long its story takes in place of its year, if it's known.
  final bool timed;

  /// Where it can be put aside (Explorar): it was.
  final VoidCallback? onAside;

  /// Called when it's opened (Buscar remembers the search then).
  final VoidCallback? onOpen;

  /// Show the console marks next to the year (a Perfil setting).
  final bool consoles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Its own world only: a change to another one builds no tile.
    final owned = ref.watchLive(
      libraryByIgdbProvider.select((all) => all[result.id]),
    );
    void open() {
      // Opened from Buscar: into its history.
      if (onOpen != null) {
        rememberSeen(ref, Ambiente.tsuki, SeenTitle.game(result));
      }
      onOpen?.call();
      showResultSheet(context, result);
    }

    void moon(Rect from, ArcFinger finger) => holdGameResult(
      context,
      ref,
      result,
      from: from,
      finger: finger,
      open: open,
      onKept: onOpen,
      onAside: onAside,
    );

    return ArcHold(
      aspect: kCoverAspect,
      onOpen: moon,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Its name still read out with the rest: only the eye goes by
            // the cover.
            Semantics(
              label: result.name,
              child: AspectRatio(
                aspectRatio: kCoverAspect,
                child: LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      ResultCover(
                        result: result,
                        width: c.maxWidth,
                        named: true,
                      ),
                      if (owned != null)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.vacio.withValues(alpha: 0.7),
                              border: Border.all(color: owned.status.color),
                            ),
                            child: Icon(
                              owned.status.icon,
                              size: 12,
                              color: owned.status.color,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            LayoutBuilder(
              builder: (context, c) => Row(
                children: [
                  if (timed && result.timeToBeat?.main != null) ...[
                    const Icon(
                      Icons.schedule_rounded,
                      size: 12,
                      color: AppColors.seron,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      flex: 8,
                      child: Text(
                        formatHours(result.timeToBeat!.main!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ),
                  ] else if (releaseLine(
                        result.year,
                        result.releaseDate,
                        precision: result.precision,
                      )
                      case final line?)
                    // A whole date with large letters: never past its cover.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth),
                      child: Text(
                        line,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.ui(
                          size: AppFontSize.caption,
                          color: AppColors.lunaFaint,
                        ),
                      ),
                    ),
                  const Spacer(),
                  // Many consoles on a narrow card: a little smaller, never
                  // out of it.
                  if (consoles)
                    Flexible(
                      flex: 8,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: PlatformIcons(
                          families: PlatformFamily.ofAll(result.platforms),
                          size: 11,
                          color: AppColors.lunaDim,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A result's cover with Constelar's frame and glow.
class ResultCover extends StatelessWidget {
  const ResultCover({
    super.key,
    required this.result,
    required this.width,
    this.named = false,
  });
  final GameResult result;
  final double width;

  /// Its name on it when there's no picture: where nothing under it says.
  final bool named;

  @override
  Widget build(BuildContext context) {
    final height = width / kCoverAspect;
    final radius = width * 0.1;
    return CoverGlow(
      color: AppColors.seron.withValues(alpha: 0.18),
      radius: radius,
      // Clipped round with nothing under the picture's edge or over it, as
      // the library's covers: the dusk only behind a missing picture.
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          width: width,
          height: height,
          decoration: result.coverUrl() == null
              ? const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.4, -0.6),
                    radius: 1.25,
                    colors: [
                      AppColors.nebulosa,
                      AppColors.abismo,
                      AppColors.vacio,
                    ],
                  ),
                )
              : null,
          child: CoverImage(
            url: result.coverUrl(
              size: width > 90 ? 't_cover_big_2x' : 't_cover_big',
            ),
            width: width,
            height: height,
            label: named ? result.name : null,
          ),
        ),
      ),
    );
  }
}

/// Words, filters or both: what IGDB finds, page by page as the grid
/// nears its end.
class _Browse extends ConsumerWidget {
  const _Browse({required this.feed});
  final GameFeed feed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final paged = ref.watchLive(gameBrowsePagesProvider(feed));
    final notifier = ref.read(gameBrowsePagesProvider(feed).notifier);
    final hide = ref.watchLive(gameSearchHideOwnedProvider);
    // Only what's hidden depends on the library: each tile hears of its own.
    final owned = hide
        ? ref.watchLive(libraryByIgdbProvider)
        : const <int, Game>{};
    final consoles = ref.watchLive(searchConsolesProvider);
    final query = feed.query;
    // The filters picked (the words may have brought more of their own).
    final picked = ref.watch(gameFiltersProvider.select((f) => !f.isEmpty));
    final intent = ref.watch(gameIntentProvider);
    final elsewhere = ref.watch(gameIntentElsewhereProvider);
    final typed = ref.watch(searchQueryProvider);
    // Asked for by what floats over the tiles, too: by then new answers may
    // have taken them away.
    void remember() {
      if (!context.mounted) return;
      rememberGameSearch(ref, ref.read(searchTextProvider));
    }

    return PagedGrid<GameResult>(
      paged: paged,
      aspect: kCoverAspect,
      accent: AppColors.seron,
      label: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(
            query.isNotEmpty ? l.searchResults : l.searchExploring,
            trailing: !picked
                ? null
                : TextButton(
                    onPressed: () =>
                        ref.read(gameFiltersProvider.notifier).clear(),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppColors.astral,
                    ),
                    child: Text(l.filtersClear),
                  ),
          ),
          // Mistyped: what was searched instead, a tap from the field.
          if (paged.corrected case final c? when query.isNotEmpty)
            CorrectedLine(
              corrected: c,
              accent: AppColors.seron,
              onTap: () => ref.read(searchPickProvider.notifier).pick(c),
            ),
          if (elsewhere != null)
            IntentLine.elsewhere(
              what: movieIntentLabel(l, elsewhere, elsewhere.service),
              world: Ambiente.sunny,
              festivity: elsewhere.festivity,
              accent: SunnyColors.sol,
              onTap: () => _inSunny(ref, typed),
            ),
          if (intent != null)
            if (query.isEmpty)
              IntentLine.understood(
                what: gameIntentLabel(l, intent),
                query: typed,
                festivity: intent.festivity,
                accent: AppColors.seron,
                onTap: () => ref.read(gameAsTypedProvider.notifier).set(typed),
              )
            else
              IntentLine.maybe(
                what: gameIntentLabel(l, intent),
                festivity: intent.festivity,
                accent: AppColors.seron,
                onTap: () {
                  final on = ref.read(gameFiltersProvider);
                  ref.read(searchTextProvider.notifier).setNow('');
                  ref
                      .read(gameFiltersProvider.notifier)
                      .set(gameFiltersOf(intent, on));
                },
              ),
        ],
      ),
      keyOf: (r) => r.id,
      tile: (context, r) =>
          ResultTile(result: r, consoles: consoles, onOpen: remember),
      tilesBy: consoles,
      // The world asked for by its name, apart from the rest: unless it's
      // theirs, and already the first thing above.
      words: query,
      leads: (r) =>
          query.isNotEmpty &&
          answers(paged.corrected ?? query, [r.name]) &&
          !ref
              .read(ownWorldsFoundProvider)
              .contains(ref.read(libraryByIgdbProvider)[r.id]?.id),
      lead: (context, r) => GameHeroCard(r, onOpen: remember),
      visible: hide ? (r) => owned[r.id] == null : null,
      note: (hidden) => hidden == 0
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                l.searchHiddenOwned(hidden),
                style: AppFonts.ui(
                  size: AppFontSize.caption,
                  color: AppColors.lunaFaint,
                ),
              ),
            ),
      onMore: notifier.more,
      onRetry: notifier.retry,
      error: (e) => _SearchError(error: e, onRetry: notifier.retry),
      noMatch: _NoMatch(query: query, filtered: picked),
    );
  }
}

/// The same words, looked for in Sunny.
void _inSunny(WidgetRef ref, String query) {
  ref.read(searchTextProvider.notifier).setNow('');
  ref.read(movieSearchTextProvider.notifier).lookFor(query);
  ref.read(ambienteActionsProvider).switchTo(Ambiente.sunny);
}

String gameIntentLabel(AppLocalizations l, SearchIntent i) => intentLabel(
  l,
  i,
  genre: l.genre,
  era: (e) => eraName(l, e),
  sort: (s) => sortName(l, s),
  places: [
    for (final f in GameFilters.filterable)
      if (i.families.contains(f)) f.label,
  ],
);

/// Todo and the Controller's consoles, as Sunny's kinds: the one picked is
/// the filter itself. Another one picked in the filters has its place at the
/// end while it's on, and so do several.
class _Consoles extends ConsumerWidget {
  const _Consoles();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final own = ref.watch(exploreFamiliesProvider);
    final on = ref.watch(gameFiltersProvider.select((f) => f.families));
    final one = on.length == 1 ? on.first : null;
    return KindSwitch<Object?>(
      accent: AppColors.seron,
      value: on.length > 1 ? #several : one,
      onChanged: (x) {
        final filters = ref.read(gameFiltersProvider);
        ref
            .read(gameFiltersProvider.notifier)
            .set(filters.copyWith(families: {if (x is PlatformFamily) x}));
      },
      items: [
        KindItem(null, l.movieKindAll, Icons.auto_awesome_mosaic_rounded),
        for (final f in [...own, if (one != null && !own.contains(one)) one])
          KindItem.drawn(
            f,
            f.label,
            (size, color) => PlatformGlyph(f, size: size, color: color),
          ),
        if (on.length > 1)
          KindItem(#several, l.searchSeveral, Icons.devices_other_rounded),
      ],
    );
  }
}

/// With nothing typed: ways into the catalog, over this year's list.
class _Doors extends ConsumerWidget {
  const _Doors();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final genres = ref.watch(gameDoorGenresProvider);
    final own = ref.watch(exploreFamiliesProvider);
    void go(GameFilters filters) {
      FocusManager.instance.primaryFocus?.unfocus();
      ref.read(gameFiltersProvider.notifier).set(filters);
    }

    return DoorSections(
      children: [
        DoorGrid(
          title: l.searchGenres,
          accent: AppColors.seron,
          doors: [
            for (final g in genres)
              Door(
                label: l.genre(g),
                icon: genreIcon(g),
                color: constellationHue(g),
                onTap: () => go(GameFilters(genre: g)),
              ),
          ],
        ),
        DoorRow(
          title: l.searchEras,
          doors: [
            for (final (i, e) in GameEra.values.indexed)
              Door(
                label: eraName(l, e),
                icon: e == GameEra.upcoming
                    ? Icons.rocket_launch_rounded
                    : null,
                color: Color.lerp(
                  AppColors.seron,
                  AppColors.astral,
                  i / (GameEra.values.length - 1),
                )!,
                onTap: () => go(GameFilters(era: e)),
              ),
          ],
        ),
        // The Controller's own are in the bar above.
        DoorRow(
          title: l.searchOtherConsoles,
          doors: [
            for (final f in GameFilters.filterable)
              if (!own.contains(f))
                Door(
                  label: f.label,
                  mark: PlatformGlyph(f, size: 18, color: AppColors.astral),
                  color: AppColors.astral,
                  onTap: () => go(GameFilters(families: {f})),
                ),
          ],
        ),
      ],
    );
  }
}

/// While a festivity lasts, a way straight to its games.
class _FestiveWay extends ConsumerWidget {
  const _FestiveWay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(festivityProvider);
    if (f == null) return const SizedBox.shrink();
    final l = context.l;
    return FestivityLine(
      festivity: f,
      title: l.explorePlayOn(festivityName(l, f)),
      accent: AppColors.seron,
      onTap: () =>
          ref.read(gameFiltersProvider.notifier).set(GameFilters(festivity: f)),
    );
  }
}

/// One opened before, again: its world if it's kept by now.
void _openSeen(BuildContext context, WidgetRef ref, SeenTitle t) {
  final igdb = int.tryParse(t.id);
  if (igdb == null) return;
  final owned = ref.read(libraryByIgdbProvider)[igdb];
  context.push(owned != null ? '/juego/${owned.id}' : '/juego/igdb/$igdb');
}

/// The history beside the filters: what was opened from Buscar and the
/// searches made, in a sheet.
class _HistorySquare extends ConsumerWidget {
  const _HistorySquare();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Watched, so the searches are there the moment it opens.
    final queries = ref.watch(gameRecentSearchesProvider).value ?? const [];
    return SearchSquare(
      icon: Icons.history_rounded,
      label: l.searchHistoryTitle,
      accent: AppColors.seron,
      onTap: () => showSearchHistory(
        context,
        ambiente: Ambiente.tsuki,
        accent: AppColors.seron,
        queries: queries,
        onQuery: ref.read(searchPickProvider.notifier).pick,
        onForgetQueries: () => forgetGameSearches(ref),
        onOpen: (t) => _openSeen(context, ref, t),
      ),
    );
  }
}

class _NoMatch extends ConsumerWidget {
  const _NoMatch({required this.query, this.filtered = false});
  final String query;

  /// Filters are on: maybe they're what leaves nothing.
  final bool filtered;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return NothingFound(
      text: query.isEmpty ? l.searchNothingFiltered : l.noWorldNamed(query),
      accent: AppColors.seron,
      ways: [
        if (filtered)
          (
            icon: Icons.filter_alt_off_rounded,
            label: l.filtersClear,
            onTap: ref.read(gameFiltersProvider.notifier).clear,
          ),
        if (query.isNotEmpty)
          (
            icon: Icons.local_movies_rounded,
            label: l.searchInWorld('Sunny'),
            onTap: () => _inSunny(ref, query),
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
  Widget build(BuildContext context) => SearchTroubleNotice(
    error: error,
    onRetry: onRetry,
    accent: AppColors.seron,
    unreachable: context.l.searchUnreachable,
    notConnectedBody: context.l.searchNotConnectedBody,
  );
}
