import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/theme/tokens.dart';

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
    if (!widget.play || MediaQuery.maybeDisableAnimationsOf(context) == true) {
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
