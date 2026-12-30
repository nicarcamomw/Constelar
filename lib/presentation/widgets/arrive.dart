import 'dart:async';
import 'dart:math' as math;
import 'dart:collection';

import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';
import 'settled_fade.dart';

/// Whether [route]'s page is still coming in: if so, [then] runs once it's
/// in, and what's returned stops the wait (null: it's in already).
///
/// A page's first frame may be laid out offstage (to measure hero
/// flights), where its animation reads as finished though it hasn't
/// started, and nothing tells a widget when it comes onstage: the
/// animation itself does, switching from that stand-in to the real one.
VoidCallback? waitForArrival(ModalRoute<Object?>? route, VoidCallback then) {
  final animation = route?.animation;
  if (route == null || animation == null) return null;
  bool coming() =>
      route.offstage || animation.status == AnimationStatus.forward;
  if (!coming()) return null;
  var done = false;
  void listener(AnimationStatus _) {
    if (done || coming()) return;
    done = true;
    animation.removeStatusListener(listener);
    then();
  }

  animation.addStatusListener(listener);
  // A page with no transition is in as soon as it's onstage, and its
  // animation, finished already, says nothing then: looked at each frame.
  void check(Duration _) {
    if (done) return;
    if (route.offstage) {
      SchedulerBinding.instance.addPostFrameCallback(check);
    } else {
      listener(animation.status);
    }
  }

  if (route.offstage) SchedulerBinding.instance.addPostFrameCallback(check);
  return () {
    done = true;
    animation.removeStatusListener(listener);
  };
}

/// What's waiting to come in once a page is in, done one per frame:
/// several heavy parts arriving together would otherwise all land on the
/// same frame.
abstract final class ArrivalLine {
  static final _line = Queue<VoidCallback>();
  static var _busy = false;

  static void add(VoidCallback step) {
    _line.add(step);
    _next();
  }

  static void remove(VoidCallback step) {
    _line.remove(step);
    _last.remove(step);
  }

  /// What can wait for all of it (a page's late parts, also those queued on
  /// this same frame): its own frame, once the line is clear.
  static final _last = Queue<VoidCallback>();

  static void whenClear(VoidCallback step) {
    _last.add(step);
    // Looked at a frame from now: what this frame queues is ahead of it.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      SchedulerBinding.instance.ensureVisualUpdate();
      SchedulerBinding.instance.addPostFrameCallback((_) => _next());
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  static void _next() {
    if (_busy) return;
    final step = _line.isNotEmpty
        ? _line.removeFirst()
        : _last.isNotEmpty
        ? _last.removeFirst()
        : null;
    if (step == null) return;
    _busy = true;
    step();
    // The next once this one's frame is drawn.
    SchedulerBinding.instance.ensureVisualUpdate();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _busy = false;
      _next();
    });
  }
}

/// A page's scroll whose parts out of sight are built ahead, a stretch per
/// frame once the page is in: scrolled to, they're there, instead of being
/// built on the frames of the scroll itself. [builder] gets how far past
/// the screen to build (as a list's scrollCacheExtent); what it puts in the list should be made outside
/// it, so growing the reach rebuilds nothing already there.
class AheadOfScroll extends StatefulWidget {
  const AheadOfScroll({
    super.key,
    required this.builder,
    this.reach = 6000,
    this.step = 500,
    this.whole = false,
  });

  final Widget Function(BuildContext context, ScrollCacheExtent ahead) builder;
  final double reach;
  final double step;

  /// All of it at once, from the start: a page built ahead, out of sight.
  final bool whole;

  @override
  State<AheadOfScroll> createState() => _AheadOfScrollState();
}

class _AheadOfScrollState extends State<AheadOfScroll> {
  late var _extent = widget.whole
      ? widget.reach
      : RenderAbstractViewport.defaultCacheExtent;
  var _started = false;
  VoidCallback? _stopWaiting;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.whole) return;
    _stopWaiting = waitForArrival(ModalRoute.of(context), _queue);
    if (_stopWaiting == null) _queue();
  }

  void _queue() {
    _stopWaiting = null;
    // Not on the frame the page settles (what waited for it lands there):
    // from the next, behind whatever else is waiting.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) ArrivalLine.add(_grow);
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _grow() {
    if (!mounted) return;
    setState(() => _extent = math.min(_extent + widget.step, widget.reach));
    if (_extent < widget.reach) ArrivalLine.add(_grow);
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    ArrivalLine.remove(_grow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, ScrollCacheExtent.pixels(_extent));
}

/// When a list's items still arrive with a flourish: only for a moment
/// after it first shows (or after it changes to another list). An item
/// scrolled to later, or scrolled back to, is simply there: no fade to
/// rebuild, no controller ticking on every card that passes.
class ArrivalWindow {
  ArrivalWindow([this.length = const Duration(milliseconds: 600)]);

  final Duration length;
  final _clock = Stopwatch();
  Object? _of;

  /// Whether an item built now arrives. [of] names the list shown: a
  /// different one opens the window again.
  bool open([Object? of]) {
    if (!_clock.isRunning || of != _of) {
      _of = of;
      _clock
        ..reset()
        ..start();
    }
    return _clock.elapsed < length;
  }
}

/// Fades its child in, rising or growing a little, once, when [play]; or
/// shows it at rest from the start. Decided when it first appears, and the
/// tree is the same either way, so nothing is rebuilt anew later.
class Arrive extends StatefulWidget {
  const Arrive({
    super.key,
    required this.play,
    required this.child,
    this.delay = Duration.zero,
    this.rise = 0,
    this.grow = 1,
    this.duration = AppMotion.normal,
    this.from = 0,
  });

  final bool play;

  /// How visible it starts: above 0, a list replacing another never shows
  /// an empty moment between them.
  final double from;
  final Widget child;
  final Duration delay;

  /// How far below it starts, in its own heights (0.08 = 8 %).
  final double rise;

  /// How big it starts (0.94 = 94 %).
  final double grow;
  final Duration duration;

  @override
  State<Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<Arrive> with SingleTickerProviderStateMixin {
  AnimationController? _c;
  Animation<double> _t = kAlwaysCompleteAnimation;
  Timer? _wait;
  var _decided = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    // Built out of sight (a tab made ahead of time): there, at rest, by
    // the time it's seen, not arriving on the first look.
    if (!widget.play ||
        MediaQuery.maybeDisableAnimationsOf(context) == true ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      return;
    }
    final c = _c = AnimationController(vsync: this, duration: widget.duration);
    _t = CurvedAnimation(parent: c, curve: AppMotion.enter);
    if (widget.delay == Duration.zero) {
      c.forward();
    } else {
      _wait = Timer(widget.delay, () {
        if (mounted) c.forward();
      });
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    if (widget.grow != 1) {
      child = ScaleTransition(
        scale: Tween(begin: widget.grow, end: 1.0).animate(_t),
        child: child,
      );
    }
    if (widget.rise != 0) {
      child = SlideTransition(
        position: Tween(
          begin: Offset(0, widget.rise),
          end: Offset.zero,
        ).animate(_t),
        child: child,
      );
    }
    return SettledFade(
      opacity: widget.from == 0
          ? _t
          : Tween(begin: widget.from, end: 1.0).animate(_t),
      child: child,
    );
  }
}

/// The [index]th of what a page opens with, settling into its place as the
/// page comes in: it starts a little below, a little more the further down
/// it is, and rises along with the page's own opening, so all of it lands
/// as one. No fade of its own on top of the page's (that was an empty page
/// first, filling up after it had already opened).
///
/// What comes late, with the page already in (it had to be fetched), fades
/// in one after another. What's scrolled back to is simply there: a list
/// makes its items again each time, and each played its entrance again.
class Settling extends StatefulWidget {
  const Settling({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  /// Past this many, it's below the first screen: just there.
  static const most = 9;

  @override
  State<Settling> createState() => _SettlingState();
}

class _SettlingState extends State<Settling> {
  bool? _late;
  Animation<double>? _along;
  CurvedAnimation? _rise;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_late != null) return;
    _late = false;
    if (widget.index >= Settling.most ||
        MediaQuery.maybeDisableAnimationsOf(context) == true ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      return;
    }
    final route = ModalRoute.of(context);
    final along = route?.animation;
    if (route == null || along == null) return;
    if (route.offstage || along.status == AnimationStatus.forward) {
      _along = along..addStatusListener(_landed);
      _rise = CurvedAnimation(parent: along, curve: AppMotion.enter);
    } else {
      final scroll = Scrollable.maybeOf(context)?.position;
      _late = scroll == null || !scroll.hasPixels || scroll.pixels <= 1;
    }
  }

  /// Landed, it stays: the page leaving (or following a finger back) goes
  /// as one.
  void _landed(AnimationStatus status) {
    final route = ModalRoute.of(context);
    if (status != AnimationStatus.completed || route?.offstage == true) return;
    setState(_letGo);
  }

  void _letGo() {
    _along?.removeStatusListener(_landed);
    _along = null;
    _rise?.dispose();
    _rise = null;
  }

  @override
  void dispose() {
    _letGo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final from = 10.0 + 7 * widget.index;
    return Arrive(
      play: _late!,
      delay: Duration(milliseconds: 30 * widget.index),
      child: AnimatedBuilder(
        animation: _rise ?? kAlwaysCompleteAnimation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, from * (1 - (_rise?.value ?? 1))),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// [placeholder] while the page it's on is still sliding in, [child] once
/// it has: what's heavy to lay out or to decode (a row of pictures, a
/// carousel) waits out the page's opening instead of tearing it. Several
/// on one page come in one frame after another, never all on one, also
/// when they're made after it opened.
class AfterArrival extends StatefulWidget {
  const AfterArrival({
    super.key,
    required this.placeholder,
    required this.child,
  });

  final Widget placeholder;
  final Widget child;

  @override
  State<AfterArrival> createState() => _AfterArrivalState();
}

class _AfterArrivalState extends State<AfterArrival> {
  VoidCallback? _stopWaiting;
  ModalRoute<Object?>? _route;
  var _arrived = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrived) return;
    final route = ModalRoute.of(context);
    if (identical(route, _route)) return;
    _route = route;
    _stopWaiting?.call();
    _stopWaiting = waitForArrival(route, _onArrived);
    if (_stopWaiting != null) return;
    if (route == null) {
      _arrived = true;
    } else {
      // Made once the page is in (what TMDB sends, landing late): still
      // in line, a frame of its own, not on the frame it lands.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) ArrivalLine.add(_show);
      });
    }
  }

  void _onArrived() {
    _stopWaiting = null;
    if (mounted) ArrivalLine.add(_show);
  }

  void _show() {
    if (mounted) setState(() => _arrived = true);
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    ArrivalLine.remove(_show);
    super.dispose();
  }

  /// Whether its placeholder showed first: then the child comes in over
  /// it, one fading into the other as it takes its own height, instead of
  /// cut to. Made with the page already in, it's the child from the start.
  bool? _waited;

  @override
  Widget build(BuildContext context) {
    final waited = _waited ??= !_arrived;
    if (!waited) return widget.child;
    // Without motion it's simply there: an AnimatedSize that takes no time
    // asks for a layout in the middle of its own.
    if (MediaQuery.disableAnimationsOf(context)) {
      return _arrived ? widget.child : widget.placeholder;
    }
    return AnimatedSize(
      duration: AppMotion.normal,
      curve: AppMotion.move,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        transitionBuilder: SettledFade.switching,
        duration: AppMotion.normal,
        switchInCurve: AppMotion.enter,
        switchOutCurve: AppMotion.exit,
        layoutBuilder: (current, previous) => Stack(
          // Each as wide as it'd be alone (not shrunk to its words).
          fit: StackFit.passthrough,
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: KeyedSubtree(
          key: ValueKey(_arrived),
          child: _arrived ? widget.child : widget.placeholder,
        ),
      ),
    );
  }
}
