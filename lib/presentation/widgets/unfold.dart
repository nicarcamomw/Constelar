import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/tokens.dart';

/// [child] unfolding from its top edge as it grows in, and folding back
/// up as it fades out, instead of appearing or leaving at once: what's
/// under it moves along with it.
///
/// It shows as it is from its first build (a page opening with it there
/// draws it whole); only a change of [open] moves it. While it folds away
/// it keeps the child it last had, so [child] may go null with it.
class Unfold extends StatefulWidget {
  const Unfold({
    super.key,
    required this.open,
    this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.normal,
  });

  final bool open;
  final Widget? child;

  /// How long it waits before it opens (several in a row coming in one
  /// after another). Folding away never waits.
  final Duration delay;
  final Duration duration;

  @override
  State<Unfold> createState() => _UnfoldState();
}

class _UnfoldState extends State<Unfold> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.open && widget.child != null ? 1 : 0,
  );
  late final _shape = CurvedAnimation(
    parent: _c,
    curve: AppMotion.move,
    reverseCurve: AppMotion.move,
  );
  late Widget? _last = widget.child;
  Timer? _wait;

  @override
  void didUpdateWidget(Unfold old) {
    super.didUpdateWidget(old);
    if (widget.child != null) _last = widget.child;
    if (widget.open == old.open) return;
    _wait?.cancel();
    // Out of sight too: gone to, it's as it should be, not moving yet.
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _c.value = widget.open ? 1 : 0;
      return;
    }
    if (!widget.open) {
      _c.reverse();
    } else if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _wait = Timer(widget.delay, () {
        if (mounted && widget.open) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _shape.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: _last,
    builder: (context, child) {
      final v = _c.value;
      if (v == 0 || child == null) return const SizedBox.shrink();
      // One shape, open or on the way: what's inside keeps its state.
      return ClipRect(
        clipBehavior: v < 1 ? Clip.hardEdge : Clip.none,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: _shape.value,
          // The fade a little behind the fold: drawn whole by the time
          // it's open, gone a little before it's shut.
          child: Opacity(opacity: Curves.easeIn.transform(v), child: child),
        ),
      );
    },
  );
}
