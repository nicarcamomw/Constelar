import 'dart:async';
import 'dart:collection';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';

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
  });

  final bool play;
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
    return FadeTransition(opacity: _t, child: child);
  }
}

/// [placeholder] while the page it's on is still sliding in, [child] once
/// it has: what's heavy to lay out or to decode (a row of pictures, a
/// carousel) waits out the page's opening instead of tearing it. Several
/// on one page come in one frame after another, never all on one.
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
    if (_stopWaiting == null) _arrived = true;
  }

  void _onArrived() {
    _stopWaiting = null;
    if (mounted) _line.add(this);
    _next();
  }

  /// What's waiting to come in, built one per frame: several heavy parts
  /// arriving together would otherwise all land on the same frame.
  static final _line = Queue<_AfterArrivalState>();
  static var _busy = false;

  static void _next() {
    if (_busy) return;
    while (_line.isNotEmpty && !_line.first.mounted) {
      _line.removeFirst();
    }
    if (_line.isEmpty) return;
    _busy = true;
    final s = _line.removeFirst();
    // ignore: invalid_use_of_protected_member
    s.setState(() => s._arrived = true);
    // The next once this one's frame is drawn.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _busy = false;
      _next();
    });
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    _line.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _arrived ? widget.child : widget.placeholder;
}
