import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Part of a page's scroll that gives way to another: when [id] says it's
/// something else (another status picked, another way of laying it out),
/// what was there fades out as it was, and what comes fades in from it.
/// With the same [id], it's kept up to date at once, with no fade.
///
/// The page stays where it's scrolled to: what comes being shorter than
/// what goes, the room it leaves is kept under it till it's scrolled away,
/// instead of the whole page jumping down to its new end.
class SliverSwap extends StatefulWidget {
  const SliverSwap({super.key, required this.id, required this.sliver});

  final Object id;
  final Widget sliver;

  /// As faint as it gets between one and the other: never an empty moment.
  static const faintest = 0.2;
  static const leaving = Duration(milliseconds: 110);
  static const coming = Duration(milliseconds: 240);

  @override
  State<SliverSwap> createState() => _SliverSwapState();
}

class _SliverSwapState extends State<SliverSwap>
    with SingleTickerProviderStateMixin {
  late final _seen = AnimationController(vsync: this, value: 1);

  /// What's shown: till it has faded out, what was there before.
  late Object _id;
  late Widget _sliver;

  /// How many times it has given way to another.
  var _turn = 0;

  @override
  void initState() {
    super.initState();
    _id = widget.id;
    _sliver = widget.sliver;
  }

  @override
  void didUpdateWidget(SliverSwap old) {
    super.didUpdateWidget(old);
    if (widget.id == _id) {
      _sliver = widget.sliver;
      // Back to it before it had gone.
      if (old.id != widget.id && _seen.value < 1) _come();
      return;
    }
    // Out of sight, or without motion: the other one, there at once.
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.getValuesNotifier(context).value.enabled) {
      _change();
      _seen.value = 1;
      return;
    }
    // Already on its way out: it goes on to the last one picked.
    if (_leaving) return;
    _leaving = true;
    _seen
        .animateTo(
          SliverSwap.faintest,
          duration: SliverSwap.leaving,
          curve: Curves.easeOut.flipped,
        )
        // Cut short (back to what was there, or gone from the page), it
        // isn't heard.
        .then((_) {
          if (!mounted || !_leaving) return;
          setState(_change);
          _come();
        });
  }

  var _leaving = false;

  void _change() {
    _leaving = false;
    _id = widget.id;
    _sliver = widget.sliver;
    _turn++;
  }

  void _come() {
    _leaving = false;
    _seen.animateTo(1, duration: SliverSwap.coming, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _seen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverMainAxisGroup(
    slivers: [
      SliverFadeTransition(
        opacity: _seen,
        sliver: KeyedSubtree(key: ValueKey(_turn), child: _sliver),
      ),
      _Room(turn: _turn),
    ],
  );
}

/// Empty room at the end, just enough for the page to stay where it's
/// scrolled to when what's above gets shorter ([turn] goes up), and only
/// till it's scrolled away.
class _Room extends LeafRenderObjectWidget {
  const _Room({required this.turn});
  final int turn;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRoom(turn);

  @override
  void updateRenderObject(BuildContext context, _RenderRoom renderObject) =>
      renderObject.turn = turn;
}

class _RenderRoom extends RenderSliver {
  _RenderRoom(this._turn);

  int _turn;
  set turn(int value) {
    if (value == _turn) return;
    _turn = value;
    _most = double.infinity;
    markNeedsLayout();
  }

  /// The most it still takes: what it last took, never more.
  double _most = 0;

  @override
  void performLayout() {
    if (_most == 0) {
      geometry = SliverGeometry.zero;
      return;
    }
    // What's left of the screen under what's above it (and what the page
    // is scrolled past it).
    final room = _most = math.min(
      _most,
      constraints.remainingPaintExtent + constraints.scrollOffset,
    );
    final seen = math.min(
      math.max(0.0, room - constraints.scrollOffset),
      constraints.remainingPaintExtent,
    );
    geometry = SliverGeometry(
      scrollExtent: room,
      paintExtent: seen,
      maxPaintExtent: room,
      cacheExtent: math.min(seen, constraints.remainingCacheExtent),
    );
  }
}
