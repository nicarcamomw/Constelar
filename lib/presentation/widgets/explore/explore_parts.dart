import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../navigation/launch_cover.dart';
import '../../state/ambiente_providers.dart' show ambienteProvider;
import '../../../core/theme/ambient_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../domain/logic/once_each.dart';
import '../../../domain/logic/set_aside.dart';
import '../../../l10n/l10n.dart';
import '../../state/explore_providers.dart'
    show exploreMissedProvider, exploreRoundProvider, exploreSeenProvider;
import '../../state/picture_tone_provider.dart';
import '../../navigation/hands_off.dart';
import '../../navigation/tab_carousel.dart';
import '../arrive.dart' show ArrivalLine, Arrive;
import '../library/status_arc.dart' show ArcFinger, ArcHold;
import '../loading_block.dart';
import '../net_image.dart';
import '../pressable.dart';
import 'hero_sky.dart';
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
    this.content,
    this.idOf,
  });

  /// What names a card: one that goes gives its place to the next, fading.
  final Object Function(int i)? idOf;

  /// How many; null while they come (a card's shape, waiting).
  final int? count;
  final IndexedWidgetBuilder itemBuilder;
  final Color accent;

  /// What names the cards shown: others come in from the first one.
  final Object? content;

  @override
  State<ExploreHero> createState() => _ExploreHeroState();
}

class _ExploreHeroState extends State<ExploreHero> {
  final _at = ValueNotifier(0.0);

  @override
  void dispose() {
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
                builder: (context) => Renewed(
                  content: widget.content,
                  child: _HeroPages(
                    count: count!,
                    itemBuilder: switch (widget.idOf) {
                      null => widget.itemBuilder,
                      final idOf => (context, i) => Renewed(
                        content: idOf(i),
                        child: widget.itemBuilder(context, i),
                      ),
                    },
                    storageKey: 'explore:hero:${widget.content}',
                    at: _at,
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

/// The cards themselves, with a hand of their own on where they are: as
/// others take their place, both are there for a moment.
class _HeroPages extends StatefulWidget {
  const _HeroPages({
    required this.count,
    required this.itemBuilder,
    required this.storageKey,
    required this.at,
  });

  final int count;
  final IndexedWidgetBuilder itemBuilder;
  final String storageKey;
  final ValueNotifier<double> at;

  @override
  State<_HeroPages> createState() => _HeroPagesState();
}

class _HeroPagesState extends State<_HeroPages> {
  late final _tones = HeroTones(HeroSky.maybeOf(context));

  /// Where these are, for what drifts in them: leaving, they stay put
  /// while [widget.at] is already the next ones'.
  final _own = ValueNotifier(0.0);

  late final _pages = PageController(viewportFraction: 0.88)
    ..addListener(_tell);

  @override
  void initState() {
    super.initState();
    // Where these are, once laid out: the ones before were elsewhere.
    SchedulerBinding.instance.addPostFrameCallback((_) => _tell());
  }

  void _tell() {
    if (!mounted || !_pages.hasClients) return;
    if (_pages.position.haveDimensions) {
      final at = _pages.page ?? 0;
      widget.at.value = _own.value = at;
      _tones.move(at);
    }
  }

  @override
  void dispose() {
    _tones.dispose();
    _pages.dispose();
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageView.builder(
    // Its own place: back on the tab, the same card.
    key: PageStorageKey(widget.storageKey),
    controller: _pages,
    itemCount: widget.count,
    itemBuilder: (context, i) => HeroSlot(
      index: i,
      at: _own,
      tones: _tones,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs + 2),
        child: widget.itemBuilder(context, i),
      ),
    ),
  );
}

/// [child] fading into the one that takes its place when [content] changes
/// (Explorar pulled down, its rows going on to others). Behind another tab
/// or with reduced motion, it's simply the other one.
class Renewed extends StatefulWidget {
  const Renewed({super.key, required this.content, required this.child});

  final Object? content;
  final Widget child;

  @override
  State<Renewed> createState() => _RenewedState();
}

class _RenewedState extends State<Renewed> with SingleTickerProviderStateMixin {
  // Not an AnimatedSwitcher: each of its children leaves in the time it was
  // born with, and these are born out of sight, where nothing takes any.
  late final _t =
      AnimationController(vsync: this, value: 1, duration: AppMotion.slow)
        ..addStatusListener((status) {
          if (status.isCompleted && _before != null) {
            setState(() => _before = null);
          }
        });

  /// The new ones come over the old, which only go once covered: there's
  /// never a hole between them.
  late final _in = CurvedAnimation(
    parent: _t,
    curve: const Interval(0, 0.75, curve: Curves.easeOut),
  );
  late final _out = CurvedAnimation(
    parent: ReverseAnimation(_t),
    curve: const Interval(0, 0.45),
  );
  Renewed? _before;

  @override
  void didUpdateWidget(Renewed old) {
    super.didUpdateWidget(old);
    if (old.content == widget.content) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _before = null;
      _t.value = 1;
      return;
    }
    _before = old;
    _t.forward(from: 0);
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    _t.dispose();
    super.dispose();
  }

  /// The one leaving can't be touched, and no poster flies from it.
  Widget _side(Renewed w, {required bool leaving}) => KeyedSubtree(
    key: ValueKey(w.content),
    child: IgnorePointer(
      ignoring: leaving,
      child: ExcludeSemantics(
        excluding: leaving,
        child: HeroMode(
          enabled: !leaving,
          child: FadeTransition(opacity: leaving ? _out : _in, child: w.child),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      if (_before case final before?) _side(before, leaving: true),
      _side(widget, leaving: false),
    ],
  );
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
class ExploreHeroCard extends ConsumerStatefulWidget {
  const ExploreHeroCard({
    super.key,
    required this.art,
    required this.cover,
    required this.title,
    required this.meta,
    required this.colors,
    required this.onTap,
    this.onHold,
    this.onLongPress,
    this.hint,
    this.mark,
    this.semantics,
  });

  /// Held: from where its cover is, with the finger still down.
  final void Function(Rect from, ArcFinger finger)? onHold;

  /// The same for a screen reader, and what it says of it.
  final VoidCallback? onLongPress;
  final String? hint;

  /// In the corner: where it stands in the library, if it's there.
  final Widget? mark;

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
  ConsumerState<ExploreHeroCard> createState() => _ExploreHeroCardState();
}

class _ExploreHeroCardState extends ConsumerState<ExploreHeroCard> {
  final _cover = GlobalKey();

  /// Its place among the cards, and the color it's asking its picture for.
  HeroSlot? _slot;
  ProviderSubscription<AsyncValue<Color?>>? _tone;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final slot = HeroSlot.maybeOf(context);
    if (slot?.index == _slot?.index && slot?.tones == _slot?.tones) return;
    _slot?.tones.drop(_slot!.index, this);
    _slot = slot;
    _askTone();
  }

  @override
  void didUpdateWidget(ExploreHeroCard old) {
    super.didUpdateWidget(old);
    if (old.art != widget.art) _askTone();
  }

  void _askTone() {
    _tone?.close();
    _tone = null;
    final slot = _slot, art = widget.art;
    if (slot == null) return;
    slot.tones.take(slot.index, this);
    // No picture (yet): nothing to take a color from.
    if (art == null) return;
    _tone = ref.listenManual(pictureToneProvider(art), (_, tone) {
      // Couldn't come: the sky keeps its own.
      if (!tone.isLoading) slot.tones.show(slot.index, this, tone.value);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _slot?.tones.drop(_slot!.index, this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = _card(context);
    return Semantics(
      button: true,
      label: widget.semantics ?? widget.title,
      hint: widget.hint,
      onLongPress: widget.onLongPress,
      excludeSemantics: true,
      child: switch (widget.onHold) {
        null => card,
        final hold => ArcHold(
          aspect: 2 / 3,
          cover: _cover,
          onOpen: hold,
          child: card,
        ),
      },
    );
  }

  /// How far ahead of its card the poster goes, and the name with it.
  static const _coverDrift = 26.0, _nameDrift = 14.0;

  Widget _card(BuildContext context) {
    final ExploreHeroCard(:art, :cover, :title, :meta, :colors, :mark) = widget;
    return Pressable(
      radius: AppRadius.card,
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: LayoutBuilder(
          builder: (context, c) {
            final dpr = MediaQuery.devicePixelRatioOf(context);
            // The picture past both edges by this much: its room to drift.
            final past = c.maxWidth * 0.08;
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
                if (art != null)
                  Positioned(
                    left: -past,
                    right: -past,
                    top: 0,
                    bottom: 0,
                    child: HeroDrift(
                      far: past,
                      child: NetImage(
                        url: art,
                        decodeWidth: ((c.maxWidth + past * 2) * dpr).round(),
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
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
                if (mark != null)
                  Positioned(
                    top: AppSpacing.md,
                    right: AppSpacing.md,
                    child: mark,
                  ),
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      HeroDrift(
                        far: -_coverDrift,
                        child: KeyedSubtree(key: _cover, child: cover),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: HeroDrift(
                          far: -_nameDrift,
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
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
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
    this.detail,
    required this.lead,
    required this.count,
    required this.tileWidth,
    required this.pictureHeight,
    required this.itemBuilder,
    this.onMore,
    this.moreLabel,
    this.accent = AppColors.luna,
    this.content,
    this.header,
    this.widthOf,
    this.height,
    this.waitingTile,
    this.idOf,
  });

  /// What names a title: one that goes leaves its room to the next ones.
  final Object Function(int i)? idOf;

  /// What names the titles shown: others fade in, from the first one.
  final Object? content;

  /// In place of its name: a banner of its own.
  final Widget? header;

  /// How wide each title is, if not all are [tileWidth].
  final double Function(int i)? widthOf;

  /// How tall a title is, if it isn't a picture with a line under it.
  final double? height;

  /// The shape of one that's still to come, if it isn't that either.
  final WidgetBuilder? waitingTile;

  /// "See all": the whole of it, in Buscar with its filters on.
  final VoidCallback? onMore;
  final String? moreLabel;
  final Color accent;

  /// Where it was left, kept (scrolled along, back on the tab).
  final String storageKey;

  /// Null while it isn't known (the services of a country, on their way).
  final String? title;

  /// What it goes by, in a line under its name.
  final String? detail;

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
        this.height ??
        pictureHeight +
            AppSpacing.sm +
            MediaQuery.textScalerOf(context).scale(18) +
            AppSpacing.xs;
    final count = this.count, widthOf = this.widthOf;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header ??
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Semantics(
                header: true,
                child: Row(
                  children: [
                    lead,
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: title == null
                          // As tall as its name will be.
                          ? Stack(
                              alignment: AlignmentDirectional.centerStart,
                              children: [
                                ExcludeSemantics(
                                  child: Text(
                                    ' ',
                                    style: AppFonts.display(
                                      size: AppFontSize.title,
                                    ),
                                  ),
                                ),
                                const LoadingBlock(width: 130, height: 16),
                              ],
                            )
                          : Text(
                              title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.display(size: AppFontSize.title),
                            ),
                    ),
                    // Its room is there before it is: what's under the name
                    // doesn't move when it comes.
                    if (moreLabel case final label?)
                      Visibility(
                        visible: onMore != null,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: SeeAll(
                          label: label,
                          color: accent,
                          onTap: onMore,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        if (detail case final detail?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              2,
              AppSpacing.page,
              0,
            ),
            child: Text(
              detail,
              style: AppFonts.ui(
                size: AppFontSize.caption,
                color: AppColors.lunaDim,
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
              itemBuilder: (context, _) =>
                  waitingTile?.call(context) ??
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LoadingBlock(
                        width: tileWidth,
                        height: pictureHeight,
                        radius: tileWidth * 0.08,
                      ),
                      const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
                      // Its year and length.
                      LoadingBlock(
                        width: tileWidth * 0.6,
                        height: 9,
                        radius: 4,
                      ),
                    ],
                  ),
            ),
            // Every tile as wide, its gap after it: laid out by arithmetic,
            // not measured one by one, and none kept alive out of sight.
            builder: (context) => Renewed(
              content: content,
              child: _Tiles(
                storageKey: '$storageKey:$content',
                ids: [for (var i = 0; i < count!; i++) idOf?.call(i) ?? i],
                widthOf: widthOf,
                tileWidth: tileWidth,
                itemBuilder: itemBuilder,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A row's titles. One of them put aside, the ones after it move up into
/// its place; brought back, they make room for it.
class _Tiles extends StatefulWidget {
  const _Tiles({
    required this.storageKey,
    required this.ids,
    required this.widthOf,
    required this.tileWidth,
    required this.itemBuilder,
  });

  final String storageKey;
  final List<Object> ids;
  final double Function(int i)? widthOf;
  final double tileWidth;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_Tiles> createState() => _TilesState();
}

class _TilesState extends State<_Tiles> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: 1,
  );
  late final _eased = CurvedAnimation(parent: _move, curve: AppMotion.move);

  /// From which one they move, how far from where they'll be, and the one
  /// that's back.
  var _from = 0, _far = 0.0;
  Object? _back;

  double _room(_Tiles w, int i) =>
      (w.widthOf?.call(i) ?? w.tileWidth) + AppSpacing.md;

  @override
  void didUpdateWidget(_Tiles old) {
    super.didUpdateWidget(old);
    final was = old.ids, now = widget.ids;
    if (listEquals(was, now)) return;
    var at = 0;
    while (at < was.length && at < now.length && was[at] == now[at]) {
      at++;
    }
    final gone = listEquals(
      [...was]..removeRange(at, at < was.length ? at + 1 : at),
      now,
    );
    final back =
        !gone &&
        listEquals(
          [...now]..removeRange(at, at < now.length ? at + 1 : at),
          was,
        );
    if ((!gone && !back) ||
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _move.value = 1;
      return;
    }
    _from = gone ? at : at + 1;
    _far = gone ? _room(old, at) : -_room(widget, at);
    _back = gone ? null : now[at];
    _move.forward(from: 0);
  }

  @override
  void dispose() {
    _eased.dispose();
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ids = widget.ids, widthOf = widget.widthOf;
    return ListView.builder(
      key: PageStorageKey(widget.storageKey),
      scrollDirection: Axis.horizontal,
      // The next screenful built ahead: its covers are on their way before
      // the row is swiped to them, sharp as they come into sight.
      scrollCacheExtent: const ScrollCacheExtent.viewport(1),
      padding: const EdgeInsets.only(
        left: AppSpacing.page,
        right: AppSpacing.page - AppSpacing.md,
      ),
      itemExtent: widthOf == null ? _room(widget, 0) : null,
      itemExtentBuilder: widthOf == null
          ? null
          : (i, _) => i < ids.length ? _room(widget, i) : null,
      addAutomaticKeepAlives: false,
      itemCount: ids.length,
      // Each keeps what it has as it moves up.
      findChildIndexCallback: (key) {
        final i = ids.indexOf((key as ValueKey<Object>).value);
        return i < 0 ? null : i;
      },
      itemBuilder: (context, i) => AnimatedBuilder(
        key: ValueKey<Object>(ids[i]),
        animation: _eased,
        builder: (context, child) {
          final t = _eased.value;
          return Transform.translate(
            offset: Offset(i >= _from ? _far * (1 - t) : 0, 0),
            child: Opacity(opacity: ids[i] == _back ? t : 1, child: child),
          );
        },
        child: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.md),
          child: widget.itemBuilder(context, i),
        ),
      ),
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
  QuietJob? _ahead;

  /// Asks out of sight, once [wait] has gone by quietly.
  void _askAhead(Duration wait) {
    _ahead?.cancel();
    _ahead = QuietJob(wait, _wake);
  }

  /// Asks now, if it hadn't.
  void _wake() {
    if (!mounted || awake) return;
    _ahead?.cancel();
    _sight?.removeListener(_look);
    setState(() => awake = true);
    _seen();
  }

  /// Which title goes in which row: each in one only.
  final _once = OnceEach();
  Object? _library;

  /// What wasn't of interest as the titles were dealt.
  var _asideThen = SetAside();

  /// [_once], for what's shown [of]: the library as it was last looked at,
  /// and the lens. Another deals all the titles again.
  ///
  /// What's put [aside] since doesn't: the title goes, the others stay where
  /// they are, and brought back it's where it was. See [leftOut].
  OnceEach once(Object of, SetAside aside) {
    if (of != _library || _once.isEmpty) {
      _library = of;
      _asideThen = aside;
      _once.clear();
    }
    return _once;
  }

  /// Whether a title put [aside] is left out of the deal: others take its
  /// room from the start.
  bool leftOut(SetAside aside, int id, {bool series = false}) =>
      aside.has(id, series: series) && _asideThen.has(id, series: series);

  (Object, List<Object?>, int)? _held;

  /// What [asked] have, all of one round, and which: while some go on to the
  /// next, what they all had before (the large cards come from several at
  /// once, and would change once for each). [of]: whose they are.
  (List<V?>, int) together<V>(Object of, List<AsyncValue<V>> asked) {
    final coming = asked.any((a) => a.isLoading);
    if (_held case (final whose, final held, final round)
        when coming && whose == of) {
      return (held.cast<V?>(), round);
    }
    final now = [for (final a in asked) a.value];
    final round = ref.read(exploreRoundProvider);
    if (!coming) _held = (of, now, round);
    return (now, round);
  }

  /// Pulled down: on to the next round. Over once [first] (the ones at the
  /// top) are here; said, if none came.
  Future<void> renew(List<Future<Object?>> Function() first) async {
    ref.read(exploreMissedProvider).askAgain();
    ref.read(exploreRoundProvider.notifier).next();
    final came = await Future.wait([
      for (final f in first())
        f.then((_) => true, onError: (Object _) => false),
    ]).timeout(const Duration(seconds: 12), onTimeout: () => const []);
    if (!mounted || came.isEmpty || came.contains(true)) return;
    showGlassSnack(
      context,
      context.l.exploreRenewFailed,
      icon: Icons.cloud_off_rounded,
      trouble: true,
    );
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
    final here = AmbientScope.of(context) == ref.read(ambienteProvider);
    // Seen before: made again.
    if (here && ref.read(exploreSeenProvider)) {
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
    } else if (here && LaunchCover.up) {
      // As the app opens: what the phone kept of its rows is there when the
      // launch screen goes.
      LaunchCover.during(25, _wake, otherwise: Duration.zero);
    } else {
      // The world the app isn't in, after the other's.
      _askAhead(exploreAheadAfter * (here ? 1 : 2));
    }
  }

  /// Gone to before it asked: it slides in with its shapes, and asks once
  /// it's in place. Its rows come together, and made on the way in they
  /// stopped the slide halfway.
  void _look() {
    if (awake || !_sight!.value.enabled) return;
    _ahead?.cancel();
    // Heard while the tabs change (mid-build): on the frame's end.
    SchedulerBinding.instance
      ..addPostFrameCallback(
        (_) => unawaited(BigMoves.over().then((_) => _wake())),
      )
      ..ensureVisualUpdate();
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

/// What names a list of titles, by [keyOf] of each: another list, another
/// name.
int contentOf<T>(Iterable<T>? items, Object Function(T) keyOf) =>
    Object.hashAll([for (final x in items ?? const Iterable.empty()) keyOf(x)]);

/// Explorar pulled down from its top, in the world's light. A short pull is
/// enough: the page gives way less and less, and what Flutter asks for (a
/// sixth of the screen) takes a finger half of it.
class ExplorePull extends StatefulWidget {
  const ExplorePull({super.key, required this.onRenew, required this.child});

  final Future<void> Function() onRenew;
  final Widget child;

  @override
  State<ExplorePull> createState() => _ExplorePullState();
}

class _ExplorePullState extends State<ExplorePull> {
  final _light = GlobalKey<RefreshIndicatorState>();

  /// How far the page has to be down when it's let go.
  static const _enough = 72.0;
  var _armed = false;

  bool _scrolled(ScrollNotification n) {
    if (n.depth != 0) return false;
    final held = switch (n) {
      ScrollUpdateNotification(:final dragDetails) => dragDetails != null,
      _ => false,
    };
    if (held) {
      final far =
          n.metrics.extentBefore == 0 &&
          n.metrics.minScrollExtent - n.metrics.pixels >= _enough;
      if (far && !_armed) unawaited(HapticFeedback.selectionClick());
      _armed = far;
    } else if (_armed &&
        (n is ScrollUpdateNotification || n is ScrollEndNotification)) {
      _armed = false;
      unawaited(_light.currentState?.show());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AmbientPalette.of(context);
    return RefreshIndicator(
      key: _light,
      color: palette.accent,
      backgroundColor: palette.deep,
      edgeOffset: MediaQuery.paddingOf(context).top,
      onRefresh: widget.onRenew,
      child: NotificationListener<ScrollNotification>(
        onNotification: _scrolled,
        child: widget.child,
      ),
    );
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
    // The other world's side of the tab isn't it.
    if (e.widget case Offstage(offstage: true)) return;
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
