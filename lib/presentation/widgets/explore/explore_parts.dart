import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../state/explore_providers.dart' show exploreSeenProvider;
import '../../navigation/hands_off.dart';
import '../../navigation/tab_carousel.dart';
import '../arrive.dart' show ArrivalLine, Arrive;
import '../loading_block.dart';
import '../net_image.dart';
import '../pressable.dart';
import '../unfold.dart';
import '../glass/glass_controls.dart';

/// Explorar's featured titles: wide cards that slide one after another,
/// the next one peeking at the edge, with where you are under them.
class ExploreHero extends StatefulWidget {
  const ExploreHero({
    super.key,
    required this.count,
    required this.itemBuilder,
    required this.accent,
  });

  /// How many; null while they come (a card's shape, waiting).
  final int? count;
  final IndexedWidgetBuilder itemBuilder;
  final Color accent;

  @override
  State<ExploreHero> createState() => _ExploreHeroState();
}

class _ExploreHeroState extends State<ExploreHero> {
  late final _pages = PageController(viewportFraction: 0.88);
  final _at = ValueNotifier(0.0);

  @override
  void initState() {
    super.initState();
    _pages.addListener(() {
      if (_pages.hasClients && _pages.position.haveDimensions) {
        _at.value = _pages.page ?? 0;
      }
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    return LayoutBuilder(
      builder: (context, c) {
        // A wide card, 16:9, under a height a tablet won't stretch.
        final height = (c.maxWidth * 0.88 * 9 / 16).clamp(150.0, 300.0);
        return Column(
          children: [
            SizedBox(
              height: height,
              child: InTurn(
                ready: count != null,
                waiting: Padding(
                  padding: EdgeInsets.symmetric(horizontal: c.maxWidth * 0.06),
                  child: const LoadingBlock(radius: AppRadius.card),
                ),
                builder: (context) => PageView.builder(
                  controller: _pages,
                  itemCount: count,
                  // Its own place: back on the tab, the same card.
                  key: const PageStorageKey('explore:hero'),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs + 2,
                    ),
                    child: widget.itemBuilder(context, i),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 6,
              child: count == null || count < 2
                  ? null
                  : RepaintBoundary(
                      child: ValueListenableBuilder(
                        valueListenable: _at,
                        builder: (context, at, _) => Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < count; i++)
                              _Dot(
                                // 1 on its own card, 0 a card away.
                                on: (1 - (at - i).abs()).clamp(0.0, 1.0),
                                accent: widget.accent,
                              ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.on, required this.accent});
  final double on;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    width: 6 + 12 * on,
    height: 6,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(3),
      color: Color.lerp(AppColors.lunaFaint, accent, on),
    ),
  );
}

/// One featured title: its wide picture, darkened toward the foot, where
/// its poster or cover sits beside its name and a line about it.
class ExploreHeroCard extends StatelessWidget {
  const ExploreHeroCard({
    super.key,
    required this.art,
    required this.cover,
    required this.title,
    required this.meta,
    required this.colors,
    required this.onTap,
    this.semantics,
  });

  /// The wide picture; none yet (or none at all): the world's own dusk.
  final String? art;

  /// Its poster or cover, small.
  final Widget cover;
  final String title;

  /// What goes under the name: the kind, the year, the rating.
  final List<Widget> meta;

  /// Two of the world's colors for the dusk behind a missing picture.
  final List<Color> colors;
  final VoidCallback onTap;

  /// What a screen reader says (by default the name).
  final String? semantics;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantics ?? title,
    excludeSemantics: true,
    child: Pressable(
      radius: AppRadius.card,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: LayoutBuilder(
          builder: (context, c) {
            final dpr = MediaQuery.devicePixelRatioOf(context);
            return Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                  ),
                ),
                if (art case final art?)
                  NetImage(
                    url: art,
                    decodeWidth: (c.maxWidth * dpr).round(),
                    filterQuality: FilterQuality.medium,
                  ),
                // The foot darkened, so the name reads over any picture.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00000000),
                        Color(0x33000000),
                        Color(0xD9000000),
                      ],
                      stops: [0.3, 0.55, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      cover,
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.display(
                                size: AppFontSize.titleLg,
                              ),
                            ),
                            if (meta.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(runSpacing: 2, children: meta),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

/// A bit of a featured card's line: an icon and a word, or a word alone.
class ExploreMeta extends StatelessWidget {
  const ExploreMeta(this.text, {super.key, this.icon, this.color});
  final String text;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.md),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: color ?? AppColors.lunaDim),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.ui(
              size: AppFontSize.caption,
              weight: FontWeight.w600,
              color: AppColors.lunaDim,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A row of Explorar: its name, then titles that slide sideways.
class ExploreShelf extends StatelessWidget {
  const ExploreShelf({
    super.key,
    required this.storageKey,
    required this.title,
    required this.lead,
    required this.count,
    required this.tileWidth,
    required this.pictureHeight,
    required this.itemBuilder,
    this.onMore,
    this.moreLabel,
    this.accent = AppColors.luna,
  });

  /// "See all": the whole of it, in Buscar with its filters on.
  final VoidCallback? onMore;
  final String? moreLabel;
  final Color accent;

  /// Where it was left, kept (scrolled along, back on the tab).
  final String storageKey;
  final String title;

  /// What stands before the name: an icon, a service's logo.
  final Widget lead;

  /// How many; null while they come (their shapes, waiting).
  final int? count;
  final double tileWidth;

  /// How tall a title's picture is; its line goes under it.
  final double pictureHeight;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    // The picture, the gap and the year under it, as big as the text is.
    final height =
        pictureHeight +
        AppSpacing.sm +
        MediaQuery.textScalerOf(context).scale(18) +
        AppSpacing.xs;
    final count = this.count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Semantics(
            header: true,
            child: Row(
              children: [
                lead,
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.display(size: AppFontSize.title),
                  ),
                ),
                if (onMore case final more?)
                  SeeAll(label: moreLabel ?? '', color: accent, onTap: more),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: height,
          child: InTurn(
            ready: count != null,
            waiting: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              itemCount: 6,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LoadingBlock(
                    width: tileWidth,
                    height: pictureHeight,
                    radius: tileWidth * 0.08,
                  ),
                  const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                  // Its year and length.
                  LoadingBlock(width: tileWidth * 0.6, height: 9, radius: 4),
                ],
              ),
            ),
            // Every tile as wide, its gap after it: laid out by arithmetic,
            // not measured one by one, and none kept alive out of sight.
            builder: (context) => ListView.builder(
              key: PageStorageKey(storageKey),
              scrollDirection: Axis.horizontal,
              // The next screenful built ahead: its covers are on their way before
              // the row is swiped to them, sharp as they come into sight.
              scrollCacheExtent: const ScrollCacheExtent.viewport(1),
              padding: const EdgeInsets.only(
                left: AppSpacing.page,
                right: AppSpacing.page - AppSpacing.md,
              ),
              itemExtent: tileWidth + AppSpacing.md,
              addAutomaticKeepAlives: false,
              itemCount: count!,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: itemBuilder(context, i),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A row of Explorar that may have nothing to show: it's there while it's
/// waited for, and one that didn't come (or came all in the library) folds
/// away, what's under it moving up along with it, instead of vanishing.
class ExploreRow extends StatelessWidget {
  const ExploreRow({super.key, required this.shelf});

  /// None: nothing to show.
  final ExploreShelf? shelf;

  @override
  Widget build(BuildContext context) => Unfold(
    open: shelf != null,
    child: shelf == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xl),
            child: shelf,
          ),
  );
}

/// How long after it's built, out of sight, Explorar asks for its rows.
const exploreAheadAfter = Duration(milliseconds: 3500);

/// Explorar asks for nothing while the app opens: built ahead (no blank
/// when its tab opens), it shows its shapes. Then, with Inicio at rest and
/// nobody touching the screen ([exploreAheadAfter]), it asks out of sight,
/// so going to it finds its rows there; or at once if it's gone to before.
/// Heard without depending on it, so switching tabs rebuilds nothing.
mixin ExploreAwake<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  var awake = false;
  ValueListenable<TickerModeData>? _sight;
  Timer? _ahead;

  /// Asks after [wait], out of sight: later if the screen is touched
  /// meanwhile, or the app is away.
  void _askAhead(Duration wait) {
    final mark = HandsOff.mark;
    _ahead?.cancel();
    _ahead = Timer(wait, () {
      if (!mounted || awake) return;
      final state = WidgetsBinding.instance.lifecycleState;
      if (HandsOff.since(mark) ||
          (state != null && state != AppLifecycleState.resumed)) {
        return _askAhead(HandsOff.more);
      }
      _sight?.removeListener(_look);
      setState(() => awake = true);
      _seen();
    });
  }

  /// Each row as last made, with what it was made from.
  final _made = <Object, (List<Object?>, Widget)>{};

  /// The row [id] made from [from], or the one made before from the same:
  /// a row that comes rebuilds itself, not every row already there.
  /// (Lists in [from] are compared item by item.)
  Widget keep(Object id, List<Object?> from, Widget Function() make) {
    final made = _made[id];
    if (made != null && _same(made.$1, from)) return made.$2;
    final w = make();
    _made[id] = (from, w);
    return w;
  }

  static bool _same(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final x = a[i], y = b[i];
      if (x is List && y is List ? !listEquals(x, y) : x != y) return false;
    }
    return true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _made.clear();
    if (awake) return;
    // Seen before (this one is the other world's, come with a change).
    if (ref.read(exploreSeenProvider)) {
      awake = true;
      return;
    }
    final sight = TickerMode.getValuesNotifier(context);
    if (identical(sight, _sight)) return;
    _sight?.removeListener(_look);
    _sight = sight..addListener(_look);
    if (sight.value.enabled) {
      sight.removeListener(_look);
      awake = true;
      _seen();
    } else {
      _askAhead(exploreAheadAfter);
    }
  }

  void _look() {
    if (awake || !_sight!.value.enabled) return;
    _ahead?.cancel();
    _sight!.removeListener(_look);
    // Heard while the tabs change (mid-build): woken on the frame's end,
    // or at once when asked from didChangeDependencies.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => awake = true);
        _seen();
      });
    } else if (mounted) {
      setState(() => awake = true);
      _seen();
    }
  }

  /// Told after the frame: a provider isn't changed mid-build.
  void _seen() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (mounted) ref.read(exploreSeenProvider.notifier).see();
  });

  @override
  void dispose() {
    _ahead?.cancel();
    _sight?.removeListener(_look);
    super.dispose();
  }
}

/// An icon before a row's name, in the world's light.
class ExploreIcon extends StatelessWidget {
  const ExploreIcon(this.icon, {super.key, required this.color});
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Icon(icon, size: 20, color: color);
}

/// The first list down a tab (under [root], its navigator) back at its
/// top at once: Buscar, opened from a row's "See all", starts at its head.
void jumpTabToTop(BuildContext? root) {
  if (root is! Element) return;
  ScrollableState? found;
  void visit(Element e) {
    if (found != null) return;
    if (e is StatefulElement &&
        e.state is ScrollableState &&
        (e.state as ScrollableState).axisDirection == AxisDirection.down) {
      found = e.state as ScrollableState;
      return;
    }
    e.visitChildren(visit);
  }

  root.visitChildren(visit);
  final p = found?.position;
  if (p != null && p.pixels != p.minScrollExtent) p.jumpTo(p.minScrollExtent);
}

/// [waiting] until [ready], then [builder]'s, one fading into the other in
/// the same room (never an empty row between them): but each made on
/// a frame of its own, one after another, when several get ready at once
/// (Explorar's rows, all come together). Ready from the start (back on
/// the tab, its rows there), it's shown at once.
class InTurn extends StatefulWidget {
  const InTurn({
    super.key,
    required this.ready,
    required this.waiting,
    required this.builder,
  });

  final bool ready;
  final Widget waiting;
  final WidgetBuilder builder;

  @override
  State<InTurn> createState() => _InTurnState();
}

class _InTurnState extends State<InTurn> {
  late var _open = widget.ready;
  var _queued = false;

  /// Its shape still going as it comes in.
  var _crossing = false;

  void _turn() {
    _queued = false;
    if (!mounted || !widget.ready) return;
    // Heard without depending on it: going away rebuilds nothing.
    final seen = TickerMode.getValuesNotifier(context).value.enabled;
    setState(() {
      _open = true;
      // Come while Explorar is behind: simply there when it's gone to.
      _crossing = seen && !MediaQuery.disableAnimationsOf(context);
    });
    // And drawn there, once quiet.
    if (!seen) TabCarousel.drawAhead(context);
  }

  @override
  void didUpdateWidget(InTurn old) {
    super.didUpdateWidget(old);
    if (!widget.ready) {
      _open = false;
      return;
    }
    if (_open || _queued) return;
    _queued = true;
    // In line after this frame: never a change mid-build.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _queued) ArrivalLine.add(_turn);
    });
  }

  @override
  void dispose() {
    ArrivalLine.remove(_turn);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Always the same tree: what's there keeps its state as its shape goes.
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!_open || _crossing)
          _Fading(
            key: const ValueKey(#waiting),
            gone: _open,
            onGone: () => setState(() => _crossing = false),
            child: widget.waiting,
          ),
        if (_open) _crossingIn(widget.builder(context)),
      ],
    );
  }

  Widget _crossingIn(Widget body) =>
      Arrive(key: const ValueKey(#here), play: _crossing, child: body);
}

/// [child] whole, and once [gone] fading away; then [onGone].
class _Fading extends StatelessWidget {
  const _Fading({
    super.key,
    required this.gone,
    required this.onGone,
    required this.child,
  });

  final bool gone;
  final VoidCallback onGone;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: gone ? 0 : 1,
      duration: AppMotion.normal,
      curve: AppMotion.enter,
      onEnd: onGone,
      child: child,
    ),
  );
}
