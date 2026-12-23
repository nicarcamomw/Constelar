import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'hands_off.dart';
import 'launch_cover.dart';

/// The tabs side by side, as a carousel over the sky: picking another one
/// slides the strip there, through the ones between (Inicio to Buscar
/// passes Biblioteca on the way).
///
/// Cheap on purpose:
/// - the tabs are already built (see WarmTab): nothing is made on the tap;
/// - each tab paints on a layer of its own, so sliding moves layers and
///   repaints nothing;
/// - only the one or two tabs the strip shows at a moment are on stage; the
///   rest stay off it, as in an IndexedStack, their state kept;
/// - only the tab picked ticks; one passing by shows as it was left.
///
/// The sky stays put behind: only the pages move.
class TabCarousel extends StatefulWidget {
  const TabCarousel({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  /// How long a slide to the next tab takes, and each tab more on the way.
  static const step = Duration(milliseconds: 300);
  static const perMore = Duration(milliseconds: 80);

  /// The tabs behind have something new to show (built ahead, caught up
  /// with a change): drawn once, off screen, at the next quiet moment,
  /// so going to one only shows what's drawn already.
  ///
  /// A tab off stage is built and laid out but never drawn, and its first
  /// drawing, the most costly, would otherwise fall on the frame it's
  /// gone to.
  static void drawAhead(BuildContext context) =>
      context.findAncestorStateOfType<_TabCarouselState>()?._drawAhead();

  @override
  State<TabCarousel> createState() => _TabCarouselState();
}

class _TabCarouselState extends State<TabCarousel>
    with SingleTickerProviderStateMixin {
  /// Where the strip is, in tabs: 0 on the first, 1.5 halfway to the third.
  late final _at = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );

  /// The tab drawn behind the screen on this frame, if any.
  int? _drawing;
  Timer? _quiet;
  final _toDraw = <int>[];

  void _drawAhead() {
    _quiet?.cancel();
    // Under the launch screen nothing else is going on: at once.
    if (LaunchCover.up) {
      _quiet = Timer(Duration.zero, _drawNext);
      return;
    }
    // Not under a finger: a tab's first drawing takes more than a frame.
    final mark = HandsOff.mark;
    _quiet = Timer(
      const Duration(milliseconds: 400),
      () => HandsOff.since(mark) ? _drawAhead() : _drawNext(),
    );
  }

  void _drawNext() {
    if (!mounted) return;
    // Not while the strip moves (or the app is away): once it's still.
    final state = WidgetsBinding.instance.lifecycleState;
    if (_at.isAnimating ||
        (state != null && state != AppLifecycleState.resumed)) {
      return _drawAhead();
    }
    if (_drawing == null && _toDraw.isEmpty) {
      _toDraw.addAll([
        for (var i = 0; i < widget.children.length; i++)
          if (i != widget.index) i,
      ]);
    }
    // One tab a frame, then none.
    setState(() => _drawing = _toDraw.isEmpty ? null : _toDraw.removeAt(0));

    if (_drawing != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _drawNext());
    }
  }

  @override
  void didUpdateWidget(TabCarousel old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    _toDraw.clear();
    _drawing = null;
    final to = widget.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _at.value = to;
      return;
    }
    // From wherever it is now: a second tap mid-slide turns it smoothly.
    final far = (to - _at.value).abs();
    final more = (far - 1).clamp(0.0, 3.0);
    _at.animateTo(
      to,
      duration: TabCarousel.step + TabCarousel.perMore * more,
      // Off at once (the tap is answered on the next frame), easing in.
      curve: const Cubic(0.3, 0, 0, 1),
    );
  }

  @override
  void dispose() {
    _quiet?.cancel();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        return AnimatedBuilder(
          animation: _at,
          builder: (context, _) {
            final at = _at.value;
            return Stack(
              fit: StackFit.expand,
              children: [
                for (final (i, child) in widget.children.indexed)
                  _Slot(
                    // Each tab keeps its place: moving is only its offset.
                    key: ValueKey(i),
                    shown: (i - at).abs() < 0.999 || i == _drawing,
                    picked: i == widget.index,
                    // Drawn ahead two screens away, clear of this one
                    // (a glow at its edge included).
                    dx:
                        (i == _drawing ? (i < at ? -2.0 : 2.0) : i - at) *
                        width *
                        (rtl ? -1 : 1),
                    child: child,
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    super.key,
    required this.shown,
    required this.picked,
    required this.dx,
    required this.child,
  });

  final bool shown;
  final bool picked;
  final double dx;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: !shown,
    child: TickerMode(
      enabled: picked,
      // A tab sliding out (or past) doesn't take touches.
      child: IgnorePointer(
        ignoring: !picked,
        child: Transform.translate(
          offset: Offset(dx, 0),
          transformHitTests: true,
          child: RepaintBoundary(child: child),
        ),
      ),
    ),
  );
}
