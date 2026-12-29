import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../state/live_watch.dart';
import '../../../widgets/explore/aside_list.dart' show asideIcon;
import '../../../widgets/sliver_fade.dart';
import '../../../widgets/arrive.dart';
import '../../../widgets/sliver_by_width.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../domain/logic/library_query.dart' show normalize;
import '../../../../domain/sunny/movie.dart';
import '../../../../domain/sunny/movie_filters.dart' show Streamer;
import '../../../../domain/sunny/movie_result.dart';
import '../../../../l10n/l10n.dart';
import '../../../navigation/app_shell.dart';
import '../../../../domain/ambiente/ambiente.dart';
import '../../../state/my_streamers_providers.dart';
import '../../../state/search_history_providers.dart';
import '../../../state/movie_providers.dart';
import 'movie_quick_menu.dart';
import '../../../widgets/library/status_arc.dart';
import '../../../widgets/loading_block.dart';
import 'movie_visuals.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/hero_flight.dart';
import '../../../widgets/net_image.dart';
import '../../../widgets/search/search_trouble_notice.dart';

/// Posters in a grid: three on a phone, more as the screen widens.
int posterColumns(double width) =>
    ((width + AppSpacing.md) / (118 + AppSpacing.md)).floor().clamp(3, 8);

/// A grid cell: the poster ([aspect] wide by tall, 2:3 by default) and a
/// line of caption under it; with two lines of name over that if [titled]
/// (people: a face doesn't say who it is).
double posterCellExtent(
  BuildContext context,
  double tile, {
  double aspect = 2 / 3,
  bool titled = false,
}) {
  final scale = MediaQuery.textScalerOf(context);
  return tile / aspect +
      AppSpacing.sm +
      (titled ? scale.scale(AppFontSize.body) * 1.2 * 2 : 0) +
      scale.scale(AppFontSize.caption) * 1.5 +
      4;
}

/// A list that goes on, as a grid: the next page comes as its end nears.
/// While another list's first page is coming, the last one stays, dimmed,
/// instead of the grid blinking away on every letter.
class PagedGrid<T> extends StatefulWidget {
  const PagedGrid({
    super.key,
    required this.paged,
    required this.label,
    required this.tile,
    required this.keyOf,
    this.tilesBy,
    required this.onMore,
    required this.onRetry,
    required this.error,
    this.visible,
    this.noMatch,
    this.end,
    this.note,
    this.aspect = 2 / 3,
    this.titled = false,
    this.accent = SunnyColors.sol,
    this.rowHeight,
    this.lead,
    this.leads,
    this.words,
  });

  final Paged<T> paged;

  /// The first one apart, on a wide card over the rest, if it [leads]:
  /// asked once as each list comes for [words], so what changes later (it's
  /// kept, say) doesn't move it.
  final Widget Function(BuildContext context, T first)? lead;
  final bool Function(T first)? leads;
  final Object? words;

  /// As a list of rows this tall (two side by side when there's room for
  /// them), not a grid of posters.
  final double? rowHeight;

  /// Its tiles carry a name over their caption (see [posterCellExtent]).
  final bool titled;

  /// The posters' shape (width / height): 2:3 for films, IGDB's covers
  /// for games.
  final double aspect;

  /// The spinners' color.
  final Color accent;

  /// The section's name, over the grid.
  final Widget label;
  final Widget Function(BuildContext context, T item) tile;

  /// What the tiles show besides their item (a setting they follow): a
  /// change makes them all again. Each is otherwise made once per item.
  final Object? tilesBy;
  final Object Function(T item) keyOf;
  final VoidCallback onMore;
  final VoidCallback onRetry;

  /// What shows when the first page fails.
  final Widget Function(Object error) error;

  /// Which items show (the rest are hidden by a setting).
  final bool Function(T item)? visible;

  /// What shows when the whole list came and nothing is in it.
  final Widget? noMatch;

  /// After the last item, once everything came.
  final Widget? end;

  /// A line under the label, given how many are hidden.
  final Widget? Function(int hidden)? note;

  @override
  State<PagedGrid<T>> createState() => _PagedGridState<T>();
}

class _PagedGridState<T> extends State<PagedGrid<T>> {
  final _arrival = ArrivalWindow();
  List<T>? _last;

  /// The list last shown (its first item's key), and whether the one now
  /// shown took the place of another: it then comes in over the old one,
  /// tile by tile, rather than from nothing.
  Object? _shownList;
  var _replacing = false;

  /// Whether the first of [_ledFor] (the words, and its key) leads.
  var _leads = false;
  Object? _ledFor;

  /// Each tile as last made, by the very item it shows: built again only
  /// for a new item. A change around the grid (the kind picked, the next
  /// results asked for) then rebuilds none of the tiles already there.
  var _tiles = Map<T, Widget>.identity();
  List<T>? _tilesFor;

  @override
  void didUpdateWidget(PagedGrid<T> old) {
    super.didUpdateWidget(old);
    if (old.tilesBy != widget.tilesBy) _tiles = Map<T, Widget>.identity();
  }

  Widget _tile(BuildContext context, T item) =>
      _tiles[item] ??= widget.tile(context, item);
  ScrollPosition? _position;
  bool _checking = false;

  /// How close to the end the next page is asked for.
  static const _ahead = 900.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _position) {
      _position?.removeListener(_check);
      _position = p?..addListener(_check);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  /// Near the end (or a list too short to scroll): the next page. Asked
  /// after the frame, never while one is being laid out.
  void _check() {
    if (_checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      final p = _position;
      final s = widget.paged;
      if (!mounted || p == null || !p.hasContentDimensions) return;
      if (s.hasMore &&
          !s.loading &&
          s.error == null &&
          p.extentAfter < _ahead) {
        widget.onMore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final paged = widget.paged;
    final fresh = paged.started ? paged.items : null;
    if (fresh != null) _last = fresh;
    final items = fresh ?? (paged.error == null ? _last : null);
    final stale = fresh == null && items != null;
    final visible = widget.visible;
    final shown = items == null || visible == null
        ? items
        : items.where(visible).toList();
    final hidden = (items?.length ?? 0) - (shown?.length ?? 0);
    // Only the tiles of what's shown are kept.
    if (!identical(shown, _tilesFor)) {
      _tilesFor = shown;
      final kept = Map<T, Widget>.identity();
      for (final item in shown ?? <T>[]) {
        final made = _tiles[item];
        if (made != null) kept[item] = made;
      }
      _tiles = kept;
    }
    if (shown != null && shown.isNotEmpty && !stale) {
      final list = widget.keyOf(shown.first);
      if (list != _shownList) {
        _replacing = _shownList != null;
        _shownList = list;
      }
      final of = (widget.words, list);
      if (of != _ledFor) {
        _ledFor = of;
        _leads =
            widget.lead != null && (widget.leads?.call(shown.first) ?? true);
      }
    }
    final note = widget.note?.call(hidden);
    final clearance = navBarClearance(context);
    // What came may not fill the screen: maybe more is needed already.
    if (!stale) _check();

    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                widget.label,
                ?note,
                // A thin line while the next results come, over the last.
                // Only built while it shows: a hidden one would keep
                // ticking every frame.
                SizedBox(
                  height: 2,
                  child: stale
                      ? LinearProgressIndicator(
                          minHeight: 2,
                          color: widget.accent,
                          backgroundColor: Colors.transparent,
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
        if (paged.error != null && !paged.started)
          _message(widget.error(paged.error!), clearance)
        else if (shown == null)
          widget.rowHeight != null
              ? _RowsSkeleton(height: widget.rowHeight!)
              : PosterSkeleton(
                  aspect: widget.aspect,
                  titled: widget.titled,
                  waking: true,
                )
        else if (shown.isEmpty && paged.done && widget.noMatch != null)
          _message(widget.noMatch!, clearance)
        else ...[
          // Dims while the next results come and brightens as they do,
          // instead of snapping either way.
          SliverFadeIn(
            dim: stale,
            snapUp: true,
            sliver: _leads && shown.isNotEmpty
                ? SliverMainAxisGroup(
                    slivers: [_lead(shown.first), _grid(shown, from: 1)],
                  )
                : _grid(shown),
          ),
          if (!stale)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.lg,
                AppSpacing.page,
                clearance,
              ),
              sliver: SliverToBoxAdapter(
                child: _ListEnd(
                  paged: paged,
                  onRetry: widget.onRetry,
                  end: widget.end,
                  accent: widget.accent,
                ),
              ),
            )
          else
            SliverToBoxAdapter(child: SizedBox(height: clearance)),
        ],
      ],
    );
  }

  Widget _message(Widget child, double clearance) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.xxl,
      AppSpacing.page,
      clearance,
    ),
    sliver: SliverToBoxAdapter(child: FadeInOnMount(child: child)),
  );

  Widget _lead(T item) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      AppSpacing.lg,
    ),
    sliver: SliverToBoxAdapter(
      child: LayoutBuilder(
        builder: (context, c) => SizedBox(
          // Lower than Explorar's: the rest is still seen under it. Room
          // for its name at the largest letters.
          height: math.max(
            (c.maxWidth * 0.46).clamp(150.0, 230.0),
            MediaQuery.textScalerOf(context).scale(88),
          ),
          child: Arrive(
            key: ValueKey(widget.keyOf(item)),
            play: _arrival.open(widget.keyOf(item)),
            delay: Duration.zero,
            from: _replacing ? SliverFadeIn.dimmed : 0,
            grow: 0.97,
            child: widget.lead!(context, item),
          ),
        ),
      ),
    ),
  );

  /// [all], or what's left of it after the one that leads ([from]).
  Widget _grid(List<T> all, {int from = 0}) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
    sliver: SliverByWidth(
      builder: (context, w) {
        final rows = widget.rowHeight;
        final cols = rows != null
            ? (w / 340).floor().clamp(1, 3)
            : posterColumns(w);
        final tile = (w - (cols - 1) * AppSpacing.md) / cols;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: rows != null ? AppSpacing.md : AppSpacing.lg,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent: rows != null
                ? MediaQuery.textScalerOf(context).scale(rows)
                : posterCellExtent(
                    context,
                    tile,
                    aspect: widget.aspect,
                    titled: widget.titled,
                  ),
          ),
          itemCount: all.length - from,
          itemBuilder: (context, i) {
            final item = all[i + from];
            // The first screenful of each list arrives; later pages, and
            // tiles scrolled back to, are simply there.
            // Taking another list's place: over it, a wave from the top
            // corner (row and column), each tile already as faint as the
            // dimmed one it replaces. A list from nothing: tile by tile.
            final replacing = _replacing;
            return Arrive(
              key: ValueKey(widget.keyOf(item)),
              play: _arrival.open(widget.keyOf(all.first)) && i < 12,
              delay: Duration(
                milliseconds: replacing ? (i ~/ cols + i % cols) * 55 : i * 35,
              ),
              from: replacing ? SliverFadeIn.dimmed : 0,
              grow: replacing ? 0.97 : 0.94,
              rise: replacing ? 0.03 : 0,
              duration: replacing ? AppMotion.slow : AppMotion.normal,
              child: _tile(context, item),
            );
          },
        );
      },
    ),
  );
}

/// The end of the list so far: the next page coming, a retry, or the end.
class _ListEnd extends StatelessWidget {
  const _ListEnd({
    required this.paged,
    required this.onRetry,
    required this.accent,
    this.end,
  });

  final Paged<Object?> paged;
  final VoidCallback onRetry;
  final Color accent;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = paged;
    if (p.error != null) {
      return Column(
        children: [
          Text(
            l.movieLoadMoreFailed,
            style: AppFonts.ui(color: AppColors.lunaDim),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              l.retry,
              style: AppFonts.ui(color: accent, weight: FontWeight.w600),
            ),
          ),
        ],
      );
    }
    if (p.hasMore) {
      // Turning only while a page is on its way: built ahead of the scroll
      // (out of sight, before the next page is asked for), a spinner would
      // tick on every frame for nothing.
      return Center(
        child: SizedBox.square(
          dimension: 22,
          child: p.loading
              ? Semantics(
                  label: l.movieLoadingMore,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: accent,
                  ),
                )
              : null,
        ),
      );
    }
    return Column(
      children: [
        ?end,
        if (p.page > 1)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              l.movieEndOfList,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaFaint,
              ),
            ),
          ),
      ],
    );
  }
}

/// Posters still on their way: the grid's shape, breathing.
class PosterSkeleton extends StatelessWidget {
  const PosterSkeleton({
    super.key,
    this.aspect = 2 / 3,
    this.titled = false,
    this.waking = false,
  });

  /// The posters' shape, as in [PagedGrid.aspect].
  final double aspect;

  /// As in [PagedGrid.titled].
  final bool titled;

  /// Waiting on the search, which says why when it takes a while.
  final bool waking;

  @override
  Widget build(BuildContext context) => waking
      ? SliverMainAxisGroup(
          slivers: [
            const SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
              sliver: SliverToBoxAdapter(child: SearchWakingHint()),
            ),
            _grid(context),
          ],
        )
      : _grid(context);

  Widget _grid(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      navBarClearance(context),
    ),
    sliver: SliverByWidth(
      builder: (context, w) {
        final cols = posterColumns(w);
        final tile = (w - (cols - 1) * AppSpacing.md) / cols;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: AppSpacing.lg,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent: posterCellExtent(
              context,
              tile,
              aspect: aspect,
              titled: titled,
            ),
          ),
          itemCount: cols * 3,
          // One shared sweep for every tile (LoadingBlock).
          itemBuilder: (context, i) => Semantics(
            label: i == 0 ? context.l.movieSearchLoading : null,
            child: _SkeletonTile(titled: titled),
          ),
        );
      },
    ),
  );
}

/// Rows of a list coming: a photo and two lines each.
class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      navBarClearance(context),
    ),
    sliver: SliverList.separated(
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, i) => Semantics(
        label: i == 0 ? context.l.movieSearchLoading : null,
        child: SizedBox(
          height: height,
          child: const Row(
            children: [
              AspectRatio(aspectRatio: 2 / 3, child: LoadingBlock(radius: 10)),
              SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(
                      widthFactor: 0.6,
                      child: LoadingBlock(height: 12, radius: 6),
                    ),
                    SizedBox(height: 8),
                    FractionallySizedBox(
                      widthFactor: 0.35,
                      child: LoadingBlock(height: 9, radius: 4),
                    ),
                    SizedBox(height: 10),
                    FractionallySizedBox(
                      widthFactor: 0.85,
                      child: LoadingBlock(height: 9, radius: 4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile({required this.titled});

  final bool titled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(child: LoadingBlock(radius: 12)),
        const SizedBox(height: AppSpacing.sm),
        if (titled) ...const [
          FractionallySizedBox(
            widthFactor: 0.8,
            child: LoadingBlock(height: 10, radius: 5),
          ),
          SizedBox(height: 6),
        ],
        const FractionallySizedBox(
          widthFactor: 0.4,
          child: LoadingBlock(height: 8, radius: 4),
        ),
      ],
    );
  }
}

/// A poster held: the half moon around it ([from]), where to keep [result]
/// or go to its page ([open]). [onKept] as it's kept; [onAside], if it can
/// be put aside, as it is (one already kept can't).
void holdMovieResult(
  BuildContext context,
  WidgetRef ref,
  MovieResult result, {
  required Rect from,
  required ArcFinger finger,
  required VoidCallback open,
  VoidCallback? onKept,
  VoidCallback? onAside,
}) {
  final l = context.l;
  final owned = ref.read(ownedMovieProvider)(result);
  final series = result.isSeries;
  final statuses = [
    for (final s in series ? MovieStatus.forSeries : MovieStatus.forMovies)
      // A new title starts as to see, watching or seen; dropping it is
      // only for one already kept.
      if (owned != null || s != MovieStatus.abandonada) s,
  ];
  final actions = ref.read(movieActionsProvider);
  showStatusArc(
    context,
    from: from,
    finger: finger,
    accent: SunnyColors.sol,
    cover: MoviePoster(
      url: MovieResult.image(result.poster, 'w342'),
      title: result.title,
      width: from.width,
    ),
    options: [
      for (final s in statuses)
        ArcOption(
          icon: s.icon,
          color: s.color,
          // A movie not yet kept: what was done ("La vi").
          label: owned == null && s == MovieStatus.vista && !series
              ? l.movieMarkSeen
              : s.label(l, series: series),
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
      final m = await actions.add(result, status);
      if (!context.mounted) return;
      showSunnySnack(
        context,
        l.movieKeptAs(m.title, status.label(l, series: series)),
        icon: status.icon,
        action: l.movieUndo,
        onAction: () => actions.delete(m),
      );
    },
  );
}

/// A poster in a grid, with no title under it: the poster says it. Under
/// it, in Sunny's orange, film or series and its year, and a movie's
/// length or a series' episodes (in someone's titles, the role they had
/// instead). A mark if already yours, and where it streams.
class MovieTile extends ConsumerWidget {
  const MovieTile({super.key, required this.result, this.onOpen, this.onAside});
  final MovieResult result;

  /// Where it can be put aside (Explorar): it was.
  final VoidCallback? onAside;

  static final _caption = AppFonts.ui(
    size: AppFontSize.caption,
    weight: FontWeight.w600,
    color: AppColors.lunaDim,
  );

  /// Called as its ficha opens (search keeps what led here).
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    // Its own title only: a change to another one kept builds no tile.
    final owned = ref.watchLive(ownedMovieProvider.select((of) => of(result)));
    final rating = result.rating;
    final role = creditRole(l, result.role);
    // Its full ficha, drawn at once from what the search already knows
    // while the rest comes.
    // Its ficha's id, and its poster's flight there and back.
    final id = owned?.id ?? Movie.idFor(result.id, series: result.isSeries);
    final tag = 'poster:$id';
    void open() {
      // Opened from Buscar: into its history.
      if (onOpen != null) {
        rememberSeen(ref, Ambiente.sunny, SeenTitle.movie(result));
      }
      onOpen?.call();
      LandingGlow.takeOff(context);
      context.push('/pelicula/${Uri.encodeComponent(id)}', extra: result);
    }

    // Read by a screen reader: the list by the poster, as before.
    void menu(Offset at) => showMovieQuickMenu(
      context,
      result,
      at: at,
      onKept: onOpen,
      onAside: onAside,
    );

    void moon(Rect from, ArcFinger finger) => holdMovieResult(
      context,
      ref,
      result,
      from: from,
      finger: finger,
      open: open,
      onKept: onOpen,
      onAside: onAside,
    );

    // What comes later (where it streams, how long it is) draws only its
    // own part: a screenful of posters isn't made again as it lands.
    return _WithLogos(
      result: result,
      builder: (context, logos, child) => Semantics(
        button: true,
        label: [
          result.title,
          result.isSeries ? l.movieSeriesBadge : l.movieMovieBadge,
          if (result.year != null) '${result.year}',
          ?role,
          if (rating != null && rating > 0) 'TMDB ${formatPercent(rating)}',
          if (owned != null) owned.status.label(l, series: result.isSeries),
          if (logos.isNotEmpty)
            l.movieStreamsOn(logos.map((p) => p.name).join(', ')),
        ].join(', '),
        hint: l.movieHoldToAdd,
        onLongPress: () {
          final box = context.findRenderObject() as RenderBox?;
          menu(
            box == null
                ? Offset.zero
                : box.localToGlobal(box.size.center(Offset.zero)),
          );
        },
        excludeSemantics: true,
        child: child,
      ),
      child: ArcHold(
        aspect: 2 / 3,
        onOpen: moon,
        child: Pressable(
          radius: AppRadius.chip,
          onTap: open,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      LandingGlow(
                        tag: tag,
                        color: SunnyColors.sol,
                        round: 0.08,
                        child: Hero(
                          tag: tag,
                          flightShuttleBuilder: flyFromBelow,
                          child: MoviePoster(
                            url: MovieResult.image(
                              result.poster,
                              c.maxWidth > 110 ? 'w342' : 'w185',
                            ),
                            title: result.title,
                            width: c.maxWidth,
                          ),
                        ),
                      ),
                      if (owned != null)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: MovieStatusDot(status: owned.status),
                        ),
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: _WithLogos(
                          result: result,
                          builder: (context, logos, _) => logos.isEmpty
                              ? const SizedBox.shrink()
                              : _TileLogos(logos),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Film or series beside the year, not over the poster.
              Row(
                children: [
                  const SizedBox(width: 1),
                  KindMark(
                    series: result.isSeries,
                    color: SunnyColors.solDeep,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: _TileLine(result: result, owned: owned, role: role),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where [result] streams, once it's known (and if it's to be shown).
class _WithLogos extends ConsumerWidget {
  const _WithLogos({required this.result, required this.builder, this.child});

  final MovieResult result;
  final Widget Function(BuildContext, List<WatchProvider>, Widget? child)
  builder;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => builder(
    context,
    ref.watchLive(searchLogosProvider)
        ? ref.watchLive(movieStreamingProvider(result.ref)).value ?? const []
        : const [],
    child,
  );
}

class _TileLogos extends ConsumerWidget {
  const _TileLogos(this.logos);
  final List<WatchProvider> logos;

  @override
  Widget build(BuildContext context, WidgetRef ref) => FadeInOnMount(
    duration: AppMotion.fast,
    child: StreamingLogos(
      providers: logos,
      mine: ref.watchLive(myStreamersProvider),
    ),
  );
}

/// Under a poster: its year, and how long it is or how many episodes it
/// has. The year is there from the start; the rest, while it's on its way,
/// is a grey line in its place, and fades in over it.
class _TileLine extends ConsumerStatefulWidget {
  const _TileLine({
    required this.result,
    required this.owned,
    required this.role,
  });

  final MovieResult result;

  /// As it's kept in the library: what it knows needs no asking.
  final Movie? owned;

  /// In someone's titles: what they did in it, in place of its length.
  final String? role;

  @override
  ConsumerState<_TileLine> createState() => _TileLineState();
}

class _TileLineState extends ConsumerState<_TileLine> {
  /// It was seen waiting: what comes then fades in. Known already, it's
  /// simply there.
  var _waited = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final _TileLine(:result, :owned, :role) = widget;
    final year = releaseLine(result.year, result.releaseDate);
    if (role != null) {
      // A role can run long: it's cut.
      return Text(
        [?year, role].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: MovieTile._caption,
      );
    }
    var minutes = result.isSeries ? null : result.runtime ?? owned?.runtime;
    var episodes = result.isSeries ? result.episodes ?? owned?.episodes : null;
    var waiting = false;
    if ((minutes ?? episodes ?? 0) <= 0) {
      // Asked for with the others on screen, together.
      final facts = ref.watchLive(movieFactsProvider(result.ref));
      waiting = facts.isLoading && !facts.hasValue;
      minutes = result.isSeries ? null : facts.value?.runtime;
      episodes = result.isSeries ? facts.value?.episodes : null;
    }
    // Not out yet, the day it comes is what matters: a whole date leaves no
    // room for how long it is.
    final coming = year != null && year != '${result.year}';
    waiting = waiting && !coming;
    if (waiting) _waited = true;
    final length = coming
        ? null
        : minutes != null
        ? formatRuntimeShort(l, minutes)
        : episodes != null
        ? l.movieEpisodesShort(episodes)
        : null;
    // The year and the length always whole: a size smaller when the poster
    // is narrow, never cut.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: _waited ? 0 : 1, end: waiting ? 0 : 1),
            duration: AppMotion.normal,
            // In its own color, not a layer each.
            builder: (context, t, _) => Text.rich(
              TextSpan(
                text: year,
                children: [
                  if (length != null)
                    TextSpan(
                      text: year == null ? length : ' · $length',
                      style: TextStyle(
                        color: AppColors.lunaDim.withValues(
                          alpha: AppColors.lunaDim.a * t,
                        ),
                      ),
                    ),
                ],
              ),
              maxLines: 1,
              style: MovieTile._caption,
            ),
          ),
          if (waiting)
            Padding(
              padding: EdgeInsets.only(left: year == null ? 0 : 8),
              child: const LoadingBlock(width: 44, height: 9, radius: 4),
            ),
        ],
      ),
    );
  }
}

/// The services a title streams on, as their own logos (TMDB keeps them
/// current), small, over a poster's corner.
class StreamingLogos extends StatelessWidget {
  const StreamingLogos({
    super.key,
    required this.providers,
    this.mine = const [],
    this.size = 20,
  });

  final List<WatchProvider> providers;

  /// The Controller's own services: first, ringed in gold.
  final List<Streamer> mine;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final p in mine.mineFirst(providers).take(3))
            if (MovieResult.image(p.logo, 'w92') case final url?)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * 0.26),
                    boxShadow: const [
                      BoxShadow(color: Color(0x99000000), blurRadius: 4),
                    ],
                    border: mine.has(p)
                        ? Border.all(color: SunnyColors.sol, width: 1.4)
                        : Border.all(
                            color: const Color(0x55FFFFFF),
                            width: 0.6,
                          ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: NetImage(
                    url: url,
                    width: size,
                    height: size,
                    decodeWidth: (size * dpr).round(),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// A role in someone's titles: the character as TMDB names it, or the job
/// (which TMDB gives in English) in the app's language.
String? creditRole(AppLocalizations l, String? role) => switch (role) {
  null => null,
  'Director' || 'Co-Director' => l.personDeptDirecting,
  'Creator' => l.personRoleCreator,
  'Screenplay' ||
  'Writer' ||
  'Story' ||
  'Novel' ||
  'Teleplay' => l.personDeptWriting,
  'Producer' || 'Executive Producer' || 'Co-Producer' => l.personDeptProduction,
  'Original Music Composer' || 'Music' || 'Composer' => l.personDeptSound,
  'Director of Photography' => l.personDeptCamera,
  'Editor' => l.personDeptEditing,
  'Self' || 'Himself' || 'Herself' || 'Themselves' => l.personRoleSelf,
  _ => role,
};

/// Someone's department, in the app's language.
String personDepartment(AppLocalizations l, String? department) =>
    switch (department) {
      'acting' => l.personDeptActing,
      'directing' => l.personDeptDirecting,
      'writing' => l.personDeptWriting,
      'production' => l.personDeptProduction,
      'sound' => l.personDeptSound,
      'camera' => l.personDeptCamera,
      'editing' => l.personDeptEditing,
      _ => l.personDeptOther,
    };

/// How tall a [PersonTile] is, before the text's scale.
const kPersonRowHeight = 108.0;

/// Someone found: their photo, their whole name, what they do, and the
/// titles they're known for, the ones in the library lit (and a mark on the
/// photo).
class PersonTile extends ConsumerWidget {
  const PersonTile({super.key, required this.person, this.onOpen});
  final PersonResult person;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final dept = personDepartment(l, person.department);
    final known = person.knownFor;
    final mine = ref.watch(
      libraryTitleKeysProvider.select(
        (keys) => [
          for (final t in known)
            if (keys.contains(normalize(t))) t,
        ],
      ),
    );
    const sep = TextSpan(text: '  ·  ');
    return Semantics(
      button: true,
      label: [
        person.name,
        dept,
        ...known,
        if (mine.isNotEmpty) l.personInLibrary(mine.join(', ')),
      ].join(', '),
      hint: l.personOpenHint,
      excludeSemantics: true,
      child: Pressable(
        radius: AppRadius.chip,
        onTap: () {
          onOpen?.call();
          context.push('/persona/${person.id}', extra: person);
        },
        child: Row(
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(
                    builder: (context, c) => Hero(
                      tag: 'persona-${person.id}',
                      child: MoviePoster(
                        url: MovieResult.image(person.photo, 'w185'),
                        title: person.name,
                        named: false,
                        width: c.maxWidth,
                        glow: 0.1,
                      ),
                    ),
                  ),
                  if (mine.isNotEmpty)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SunnyColors.ocaso.withValues(alpha: 0.9),
                          border: Border.all(
                            color: SunnyColors.sol.withValues(alpha: 0.8),
                          ),
                        ),
                        child: const Icon(
                          Icons.wb_sunny_rounded,
                          size: 13,
                          color: SunnyColors.sol,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.bodyLg,
                      weight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    dept,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.ui(
                      size: AppFontSize.caption,
                      color: AppColors.lunaDim,
                    ),
                  ),
                  if (known.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text.rich(
                      TextSpan(
                        children: [
                          for (final (i, t) in known.indexed) ...[
                            if (i > 0) sep,
                            TextSpan(
                              text: t,
                              style: mine.contains(t)
                                  ? const TextStyle(
                                      color: SunnyColors.sol,
                                      fontWeight: FontWeight.w600,
                                    )
                                  : null,
                            ),
                          ],
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.ui(
                        size: AppFontSize.caption,
                        color: AppColors.lunaFaint,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.lunaFaint,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Dirigida por Christopher Nolan" (a series: "Creada por..."), each name
/// TMDB knows a tap away from their titles.
class MakersLine extends StatelessWidget {
  const MakersLine({
    super.key,
    required this.series,
    required this.names,
    this.makers = const [],
  });

  final bool series;
  final List<String> names;

  /// The same people with their TMDB ids (the details'), when known.
  final List<CastMember> makers;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    const mark = '\u0001';
    final template = series ? l.movieCreatedBy(mark) : l.movieDirectedBy(mark);
    final at = template.indexOf(mark);
    final style = AppFonts.ui(color: AppColors.lunaDim);
    final ids = {
      for (final m in makers)
        if (m.id != null) m.name: m,
    };
    return Wrap(
      children: [
        if (at > 0) Text(template.substring(0, at), style: style),
        for (final (i, name) in names.indexed) ...[
          if (ids[name] case final m?)
            Semantics(
              link: true,
              hint: l.personOpenHint,
              child: Pressable(
                radius: 8,
                onTap: () => context.push(
                  '/persona/${m.id}',
                  extra: PersonResult(id: m.id!, name: name, photo: m.photo),
                ),
                child: Text(
                  name,
                  style: AppFonts.ui(
                    color: SunnyColors.alba,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            Text(name, style: style),
          if (i < names.length - 1) Text(', ', style: style),
        ],
        if (at + 1 < template.length)
          Text(template.substring(at + 1), style: style),
      ],
    );
  }
}
