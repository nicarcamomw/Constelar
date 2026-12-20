import 'package:flutter/material.dart';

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

  @override
  void didUpdateWidget(TabCarousel old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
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
                    shown: (i - at).abs() < 0.999,
                    picked: i == widget.index,
                    dx: (i - at) * width * (rtl ? -1 : 1),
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
